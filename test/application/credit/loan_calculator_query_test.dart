import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/domain/credit/service/installment/installment_contract_origination_service.dart';
import 'package:smartflow/domain/credit/service/installment/installment_plan_engine.dart';
import 'package:smartflow/domain/credit/valobj/installment_plan_operation.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';

void main() {
  const query = LoanCalculatorQueryImpl();
  for (final currency in [Currency.usd, Currency.jpy]) {
    test(
      '${currency.code} calculation and prepayment retain original currency',
      () {
        final principal = Money(
          minorUnits: 1200 * currency.scale,
          currency: currency,
        );
        final prepaid = Money(
          minorUnits: 100 * currency.scale,
          currency: currency,
        );
        final terms = InstallmentContractTerms.singleStage(
          totalPeriods: 2,
          firstDate: DateTime(2026, 2, 1),
          method: InstallmentRepaymentMethod.equalPrincipal,
          accrual: InterestAccrualMethod.monthly,
          currency: Currency.cny,
        ).planTerms(principal, DateTime(2026, 1, 1));
        final result = query.calculate(terms);
        expect(result.totalPrincipal, principal);
        expect(result.totalInterest, Money.zero(currency));
        expect(result.totalFee, Money.zero(currency));
        final unchanged = query.simulateChanges(
          LoanChangeSimulationRequest(
            terms: terms,
            operations: const InstallmentPlanOperations(),
          ),
        );
        expect(unchanged.prepaymentPrincipal, Money.zero(currency));
        final changed = query.simulateChanges(
          LoanChangeSimulationRequest(
            terms: terms,
            operations: InstallmentPlanOperations(
              principalReductions: [
                PrincipalReduction(
                  date: DateTime(2026, 2, 2),
                  principal: prepaid,
                ),
              ],
            ),
          ),
        );
        expect(changed.prepaymentPrincipal, prepaid);
        expect(changed.totalRepayment, principal);
      },
    );
  }
  const onePercentMonthly = InterestRate(
    ppm: 10000,
    period: InterestRatePeriod.monthly,
  );

  InstallmentPlanTerms textbookTerms() {
    return InstallmentPlanTerms(
      principal: const Money(minorUnits: 1200000, currency: Currency.cny),
      borrowingDate: DateTime(2026, 1, 10),
      stages: [
        AmortizingStage(
          dates: IntervalRepaymentDates(
            firstDate: DateTime(2026, 2, 10),
            count: 12,
          ),
          method: InstallmentRepaymentMethod.equalInstallment,
          rate: onePercentMonthly,
          fee: const Money(minorUnits: 0, currency: Currency.cny),
        ),
      ],
    );
  }

  test('calculate returns periods, stage summary, totals and metrics', () {
    final calculation = query.calculate(textbookTerms());

    expect(calculation.periods, hasLength(12));
    expect(
      calculation.periods.first.principal,
      const Money(minorUnits: 94619, currency: Currency.cny),
    );
    expect(
      calculation.periods.first.interest,
      const Money(minorUnits: 12000, currency: Currency.cny),
    );
    expect(
      calculation.periods.first.remainingPrincipal,
      const Money(minorUnits: 1105381, currency: Currency.cny),
    );
    expect(
      calculation.periods.last.remainingPrincipal,
      Money.zero(Currency.cny),
    );
    expect(
      calculation.totalPrincipal,
      const Money(minorUnits: 1200000, currency: Currency.cny),
    );
    expect(
      calculation.totalInterest,
      const Money(minorUnits: 79423, currency: Currency.cny),
    );
    expect(calculation.totalFee, Money.zero(Currency.cny));
    expect(
      calculation.totalRepayment,
      const Money(minorUnits: 1279423, currency: Currency.cny),
    );
    final stage = calculation.stages.single;
    expect(stage.index, 0);
    expect(stage.firstPeriodNo, 1);
    expect(stage.lastPeriodNo, 12);
    expect(
      stage.installmentAmount,
      const Money(minorUnits: 106619, currency: Currency.cny),
    );
    expect(
      stage.lastPeriodDifference,
      const Money(minorUnits: -5, currency: Currency.cny),
    );
    expect(calculation.metrics.isAvailable, isTrue);
    expect(calculation.metrics.monthlyIrr, closeTo(0.01, 0.0015));
  });

  test('stage index points at the position within all stages', () {
    final calculation = query.calculate(
      InstallmentPlanTerms(
        principal: const Money(minorUnits: 10000, currency: Currency.cny),
        borrowingDate: DateTime(2026, 1, 1),
        stages: [
          DefermentStage(until: DateTime(2026, 6, 1)),
          AmortizingStage(
            dates: IntervalRepaymentDates(
              firstDate: DateTime(2026, 7, 1),
              count: 2,
            ),
            method: InstallmentRepaymentMethod.equalPrincipal,
            fee: const Money(minorUnits: 0, currency: Currency.cny),
          ),
        ],
      ),
    );

    expect(calculation.stages.single.index, 1);
    expect(calculation.periods.map((p) => p.periodNo), [1, 2]);
  });

  test(
    'prepayment simulation applies the reduction from its effective interest period',
    () {
      final base = query.calculate(textbookTerms());
      final simulation = query.simulateChanges(
        LoanChangeSimulationRequest(
          terms: textbookTerms(),
          operations: InstallmentPlanOperations(
            principalReductions: [
              PrincipalReduction(
                date: DateTime(2026, 6, 15),
                principal: const Money(
                  minorUnits: 500000,
                  currency: Currency.cny,
                ),
              ),
            ],
          ),
        ),
      );

      expect(simulation.periods, hasLength(12));
      for (var i = 0; i < 6; i++) {
        expect(simulation.periods[i].principal, base.periods[i].principal);
        if (i < 5) {
          expect(simulation.periods[i].interest, base.periods[i].interest);
        }
      }
      expect(simulation.periods[6].principal, isNot(base.periods[6].principal));
      final principalSum = simulation.periods.fold<int>(
        0,
        (sum, period) => sum + period.principal.minorUnits,
      );
      expect(principalSum + 500000, 1200000);
      expect(simulation.totalInterest.minorUnits, lessThan(79423));
      expect(
        simulation.interestChange,
        simulation.totalInterest -
            const Money(minorUnits: 79423, currency: Currency.cny),
      );
      expect(
        simulation.periods[5].remainingPrincipal.minorUnits,
        lessThan(base.periods[5].remainingPrincipal.minorUnits),
      );
      expect(
        simulation.periods.last.remainingPrincipal,
        Money.zero(Currency.cny),
      );
    },
  );

  test('prepayment simulation preserves quarterly and annual rhythms', () {
    for (final months in [3, 12]) {
      final simulation = query.simulateChanges(
        LoanChangeSimulationRequest(
          terms: InstallmentPlanTerms(
            principal: const Money(minorUnits: 1200000, currency: Currency.cny),
            borrowingDate: DateTime(2026, 1, 1),
            stages: [
              AmortizingStage(
                dates: IntervalRepaymentDates(
                  firstDate: DateTime(2026, 1 + months, 1),
                  count: 4,
                  intervalMonths: months,
                ),
                method: InstallmentRepaymentMethod.equalPrincipal,
                rate: onePercentMonthly,
                accrual: months == 12
                    ? InterestAccrualMethod.annual
                    : InterestAccrualMethod.monthly,
                fee: const Money(minorUnits: 0, currency: Currency.cny),
              ),
            ],
          ),
          operations: InstallmentPlanOperations(
            principalReductions: [
              PrincipalReduction(
                date: DateTime(2026, 1 + months, 2),
                principal: const Money(
                  minorUnits: 300000,
                  currency: Currency.cny,
                ),
              ),
            ],
          ),
        ),
      );

      expect(
        simulation.periods.first.interest,
        simulation.original.periods.first.interest,
      );
      expect(
        simulation.periods[1].interest.minorUnits,
        months == 3 ? 18300 : 73100,
      );
      expect(simulation.periods[1].date, DateTime(2026, 1 + 2 * months, 1));
      expect(
        simulation.periods.last.remainingPrincipal,
        Money.zero(Currency.cny),
      );
    }
  });

  for (final prepaymentMinor in [10000, 50000]) {
    test(
      'balloon simulation matches contract after prepaying $prepaymentMinor',
      () {
        const principal = Money(minorUnits: 100000, currency: Currency.cny);
        final borrowingDate = DateTime(2026, 1, 1);
        final terms = InstallmentContractTerms(
          stages: [
            InstallmentContractStage(
              id: 'balloon',
              terms: AmortizingStage(
                dates: IntervalRepaymentDates(
                  firstDate: DateTime(2026, 2, 1),
                  count: 4,
                ),
                method: InstallmentRepaymentMethod.equalPrincipal,
                rate: onePercentMonthly,
                endPrincipal: const Money(
                  minorUnits: 60000,
                  currency: Currency.cny,
                ),
                fee: const Money(minorUnits: 0, currency: Currency.cny),
              ),
            ),
          ],
        );
        var nextId = 0;
        final loan = const InstallmentContractOriginationService()
            .originateDisbursement(
              contractId: 'loan',
              liabilityAccountId: 'liability',
              terms: InstallmentOriginationTerms(
                principal: principal,
                borrowingDate: borrowingDate,
                stageTerms: terms,
              ),
              createdAt: borrowingDate,
              newScheduleId: () => 'schedule-${nextId++}',
            );
        final date = DateTime(2026, 1, 15);
        final simulation = query.simulateChanges(
          LoanChangeSimulationRequest(
            terms: terms.planTerms(principal, borrowingDate),
            operations: InstallmentPlanOperations(
              principalReductions: [
                PrincipalReduction(
                  date: date,
                  principal: Money(
                    minorUnits: prepaymentMinor,
                    currency: Currency.cny,
                  ),
                ),
              ],
            ),
          ),
        );
        final actual = const InstallmentPlanEngine()
            .generate(
              loan.contract.stageTerms.planTerms(principal, borrowingDate),
              operations: InstallmentPlanOperations(
                principalReductions: [
                  PrincipalReduction(
                    date: date,
                    principal: Money(
                      minorUnits: prepaymentMinor,
                      currency: Currency.cny,
                    ),
                  ),
                ],
              ),
            )
            .entries;

        expect(
          simulation.periods.map((r) => r.principal),
          actual.map((r) => r.expectedPrincipal),
        );
        expect(
          simulation.periods.map((r) => r.interest),
          actual.map((r) => r.expectedInterest),
        );
        expect(
          simulation.periods.map((r) => r.date),
          actual.map((r) => r.expectedRepaymentDate),
        );
        expect(
          simulation.periods.last.remainingPrincipal,
          Money.zero(Currency.cny),
        );
        expect(
          simulation.totalInterest.minorUnits,
          prepaymentMinor == 10000 ? 3177 : 1950,
        );
        expect(
          simulation.interestChange.minorUnits,
          prepaymentMinor == 10000 ? -223 : -1450,
        );
      },
    );
  }

  test('prepayment simulation supports deferment and rejects bad inputs', () {
    final multiStage = InstallmentPlanTerms(
      principal: const Money(minorUnits: 10000, currency: Currency.cny),
      borrowingDate: DateTime(2026, 1, 1),
      stages: [
        DefermentStage(until: DateTime(2026, 6, 1)),
        AmortizingStage(
          dates: IntervalRepaymentDates(
            firstDate: DateTime(2026, 7, 1),
            count: 2,
          ),
          method: InstallmentRepaymentMethod.equalPrincipal,
          fee: const Money(minorUnits: 0, currency: Currency.cny),
        ),
      ],
    );

    final deferred = query.simulateChanges(
      LoanChangeSimulationRequest(
        terms: multiStage,
        operations: InstallmentPlanOperations(
          principalReductions: [
            PrincipalReduction(
              date: DateTime(2026, 6, 15),
              principal: const Money(minorUnits: 1000, currency: Currency.cny),
            ),
          ],
        ),
      ),
    );
    expect(deferred.periods.map((p) => p.principal.minorUnits), [5000, 4000]);
    expect(deferred.periods.last.remainingPrincipal, Money.zero(Currency.cny));
    expect(
      () => query.simulateChanges(
        LoanChangeSimulationRequest(
          terms: textbookTerms(),
          operations: InstallmentPlanOperations(
            principalReductions: [
              PrincipalReduction(
                date: DateTime(2025, 6, 15),
                principal: const Money(
                  minorUnits: 1000,
                  currency: Currency.cny,
                ),
              ),
            ],
          ),
        ),
      ),
      throwsA(isA<BusinessException>()),
    );
    expect(
      () => query.simulateChanges(
        LoanChangeSimulationRequest(
          terms: textbookTerms(),
          operations: InstallmentPlanOperations(
            principalReductions: [
              PrincipalReduction(
                date: DateTime(2026, 6, 15),
                principal: Money.zero(Currency.cny),
              ),
            ],
          ),
        ),
      ),
      throwsA(isA<BusinessException>()),
    );
  });

  for (final paid in [1, 2]) {
    test(
      'prepayment after period $paid retains stage rules, fees and earlier periods',
      () {
        final terms = InstallmentPlanTerms(
          principal: const Money(minorUnits: 120000, currency: Currency.cny),
          borrowingDate: DateTime(2026, 1, 1),
          stages: [
            DefermentStage(until: DateTime(2026, 2, 1)),
            AmortizingStage(
              dates: IntervalRepaymentDates(
                firstDate: DateTime(2026, 3, 1),
                count: 2,
              ),
              method: InstallmentRepaymentMethod.interestFirst,
              rate: onePercentMonthly,
              fee: const Money(minorUnits: 2000, currency: Currency.cny),
            ),
            AmortizingStage(
              dates: IntervalRepaymentDates(
                firstDate: DateTime(2026, 5, 1),
                count: 2,
              ),
              method: InstallmentRepaymentMethod.equalPrincipal,
              rate: onePercentMonthly,
              fee: const Money(minorUnits: 4000, currency: Currency.cny),
            ),
          ],
        );
        final result = query.simulateChanges(
          LoanChangeSimulationRequest(
            terms: terms,
            operations: InstallmentPlanOperations(
              principalReductions: [
                PrincipalReduction(
                  date: DateTime(2026, paid + 2, 2),
                  principal: const Money(
                    minorUnits: 30000,
                    currency: Currency.cny,
                  ),
                ),
              ],
            ),
          ),
        );
        expect(
          result.periods.map((p) => p.principal.minorUnits),
          paid == 1 ? [0, 0, 45000, 45000] : [0, 0, 60000, 30000],
        );
        expect(result.periods.map((p) => p.interest.minorUnits), [
          1200,
          paid == 1 ? 940 : 1200,
          paid == 1 ? 900 : 910,
          paid == 1 ? 450 : 300,
        ]);
        expect(result.periods.map((p) => p.fee.minorUnits), [
          1000,
          1000,
          2000,
          2000,
        ]);
        expect(result.interestChange.minorUnits, paid == 1 ? -710 : -590);
        expect(result.totalFee.minorUnits, 6000);
        expect(result.stages.map((s) => s.index), [1, 2]);
        expect(
          result.periods.last.remainingPrincipal,
          Money.zero(Currency.cny),
        );
        expect(result.periods.map((p) => p.date), [
          for (var month = 3; month <= 6; month++) DateTime(2026, month, 1),
        ]);
      },
    );
  }
}
