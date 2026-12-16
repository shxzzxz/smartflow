// 顶层分层 import / export 边界守护测试。
//
// 约束目标：
// - domain 不依赖 application / infrastructure / feature / app / Flutter UI / Drift / Riverpod。
// - application 可依赖 domain 和 core，不依赖 infrastructure / feature / app。
// - infrastructure 可依赖 application、domain、core，不依赖 feature / app。
// - design_system 可独立复用，只有调试路由可引入 Showcase 入口。
// - feature 和 showcase 可引用稳定领域值类型，但不直接依赖 domain service / port / infrastructure。
// - ledger domain 不依赖 credit domain。

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('顶层分层 import / export 边界', () {
    test('设计系统独立，只有调试路由可导入 Showcase 入口', () {
      final violations = <_Violation>[];
      for (final file in _dartFiles('lib')) {
        violations.addAll(_uiBoundaryViolations(file, _dependencies(file)));
      }
      _assertClean(violations);
    });

    test('相对路径和包路径的导入、转导出及条件分支均受约束', () {
      final file = File('lib/design_system/widget/example.dart');
      final dependencies = _parseDependencies(file, '''
        import '../../feature/page.dart';
        import 'package:smartflow/application/settings.dart';
        export
          '../../core/money.dart';
        export 'package:smartflow/design_system/theme.dart'
          if (dart.library.io) 'package:smartflow/domain/account.dart';
        export 'package:flutter_riverpod/flutter_riverpod.dart';
      ''');
      expect(
        _uiBoundaryViolations(file, dependencies).map((v) => v.importPath),
        [
          '../../feature/page.dart',
          'package:smartflow/application/settings.dart',
          '../../core/money.dart',
          'package:smartflow/domain/account.dart',
          'package:flutter_riverpod/flutter_riverpod.dart',
        ],
      );
    });

    test('业务层和生产组件不能引用或转导出调试示例', () {
      for (final layer in [
        'domain',
        'application',
        'infrastructure',
        'feature',
      ]) {
        final file = File('lib/$layer/example.dart');
        final dependencies = _parseDependencies(file, '''
          import '../showcase/showcase_page.dart';
          export 'package:smartflow/showcase/example/preview.dart';
          export '../design_system/theme.dart';
        ''');
        expect(
          _uiBoundaryViolations(file, dependencies).map((v) => v.importPath),
          [
            '../showcase/showcase_page.dart',
            'package:smartflow/showcase/example/preview.dart',
            if (layer != 'feature') '../design_system/theme.dart',
          ],
          reason: file.path,
        );
      }
    });

    test('路由不能转导出 Showcase 入口或引用内部示例', () {
      final router = File('lib/app/router.dart');
      final dependencies = _parseDependencies(router, '''
        import '../showcase/showcase_page.dart';
        import 'package:smartflow/showcase/example/preview.dart';
        export '../showcase/showcase_page.dart';
      ''');
      expect(
        _uiBoundaryViolations(router, dependencies).map((v) => v.importPath),
        [
          'package:smartflow/showcase/example/preview.dart',
          '../showcase/showcase_page.dart',
        ],
      );
    });

    test('金额核心和业务层不依赖 feature', () {
      final violations = <_Violation>[];
      for (final root in [
        'lib/core',
        'lib/domain',
        'lib/application',
        'lib/infrastructure',
      ]) {
        for (final file in _dartFiles(root)) {
          for (final dependency in _dependencyPaths(file)) {
            final target = _libPathForImport(file, dependency);
            if (target?.startsWith('feature/') ?? false) {
              violations.add(
                _Violation(file, dependency, '金额核心和业务层不能依赖 feature'),
              );
            }
          }
        }
      }
      _assertClean(violations);
    });

    test('domain 不依赖外层和技术实现', () {
      final violations = <_Violation>[];
      const forbiddenRoots = <String>[
        'application/',
        'infrastructure/',
        'feature/',
        'app/',
      ];
      const forbiddenPackages = <String>[
        'package:drift/',
        'package:flutter/',
        'package:flutter_riverpod/',
        'package:riverpod_annotation/',
      ];

      for (final file in _dartFiles('lib/domain')) {
        for (final importPath in _dependencyPaths(file)) {
          final target = _libPathForImport(file, importPath);
          if (target != null) {
            for (final root in forbiddenRoots) {
              if (target.startsWith(root)) {
                violations.add(
                  _Violation(file, importPath, 'domain 不能依赖 $root'),
                );
              }
            }
          }
          for (final package in forbiddenPackages) {
            if (importPath.startsWith(package)) {
              violations.add(
                _Violation(file, importPath, 'domain 不能依赖技术包 $package'),
              );
            }
          }
        }
      }
      _assertClean(violations);
    });

    test('application 不依赖外层实现', () {
      final violations = <_Violation>[];
      const forbiddenRoots = <String>['infrastructure/', 'feature/', 'app/'];
      const forbiddenPackages = <String>[
        'package:drift/',
        'package:flutter/',
        'package:flutter_riverpod/',
        'package:riverpod_annotation/',
      ];

      for (final file in _dartFiles('lib/application')) {
        for (final importPath in _dependencyPaths(file)) {
          final target = _libPathForImport(file, importPath);
          if (target != null) {
            for (final root in forbiddenRoots) {
              if (target.startsWith(root)) {
                violations.add(
                  _Violation(file, importPath, 'application 不能依赖 $root'),
                );
              }
            }
          }
          for (final package in forbiddenPackages) {
            if (importPath.startsWith(package)) {
              violations.add(
                _Violation(file, importPath, 'application 不能依赖技术包 $package'),
              );
            }
          }
        }
      }
      _assertClean(violations);
    });

    test('infrastructure 不依赖 UI/app 层', () {
      final violations = <_Violation>[];
      const forbiddenRoots = <String>['feature/', 'app/'];

      for (final file in _dartFiles('lib/infrastructure')) {
        for (final importPath in _dependencyPaths(file)) {
          final target = _libPathForImport(file, importPath);
          if (target == null) continue;
          for (final root in forbiddenRoots) {
            if (target.startsWith(root)) {
              violations.add(
                _Violation(file, importPath, 'infrastructure 不能依赖 $root'),
              );
            }
          }
        }
      }
      _assertClean(violations);
    });

    test('feature/showcase 不直接依赖领域实现或 infrastructure', () {
      final violations = <_Violation>[];

      for (final rootPath in ['lib/feature', 'lib/showcase']) {
        for (final file in _dartFiles(rootPath)) {
          for (final importPath in _dependencyPaths(file)) {
            final target = _libPathForImport(file, importPath);
            if (target == null) continue;
            final dependsOnDomainImplementation = RegExp(
              r'^domain/[^/]+/(?:[^/]+/)*(service|port)/',
            ).hasMatch(target);
            if (target.startsWith('infrastructure/') ||
                dependsOnDomainImplementation) {
              violations.add(
                _Violation(file, importPath, 'UI 层不能直接依赖领域实现或基础设施'),
              );
            }
          }
        }
      }
      _assertClean(violations);
    });

    test('feature/showcase 通过信贷 application facade 访问信贷实现', () {
      final violations = <_Violation>[];
      const forbiddenRoots = <String>[
        'domain/credit/service/',
        'domain/credit/port/',
        'infrastructure/credit/',
      ];
      const allowedApplicationFacades = <String>{
        'application/credit/credit_command_api.dart',
        'application/credit/credit_query_api.dart',
      };

      for (final rootPath in ['lib/feature', 'lib/showcase']) {
        for (final file in _dartFiles(rootPath)) {
          for (final importPath in _dependencyPaths(file)) {
            final target = _libPathForImport(file, importPath);
            if (target == null) continue;
            for (final root in forbiddenRoots) {
              if (target.startsWith(root)) {
                violations.add(
                  _Violation(file, importPath, 'UI 层不能直接依赖 $root'),
                );
              }
            }
            if (target.startsWith('application/credit/') &&
                !allowedApplicationFacades.contains(target)) {
              violations.add(
                _Violation(file, importPath, 'UI 层访问信贷 application 必须经 facade'),
              );
            }
          }
        }
      }
      _assertClean(violations);
    });

    test('ledger domain 不依赖其他业务域', () {
      final violations = <_Violation>[];
      for (final file in _dartFiles('lib/domain/ledger')) {
        for (final importPath in _dependencyPaths(file)) {
          final target = _libPathForImport(file, importPath) ?? importPath;
          if (target.startsWith('domain/') &&
              !target.startsWith('domain/ledger/')) {
            violations.add(_Violation(file, importPath, 'ledger 不能依赖其他业务域'));
          }
        }
      }
      _assertClean(violations);
    });

    test('ledger domain 不编码账户画像身份', () {
      final violations = <_Violation>[];
      final profileIdentity = RegExp(
        r'''(?:ledger|credit)\.(?:fund|advance|receivable|payable|credit|loan)''',
      );
      for (final file in _dartFiles('lib/domain/ledger')) {
        final content = file.readAsStringSync();
        for (final match in profileIdentity.allMatches(content)) {
          violations.add(
            _Violation(file, match.group(0)!, 'ledger domain 不能识别账户画像 key'),
          );
        }
      }
      _assertClean(violations);
    });

    test('credit application 不直接依赖 ledger application', () {
      final violations = <_Violation>[];
      for (final file in _dartFiles('lib/application/credit')) {
        for (final importPath in _dependencyPaths(file)) {
          final target = _libPathForImport(file, importPath);
          if (target != null && target.startsWith('application/ledger/')) {
            violations.add(
              _Violation(
                file,
                importPath,
                'credit application 必须通过 credit domain port 访问 ledger',
              ),
            );
          }
        }
      }
      _assertClean(violations);
    });

    test('intake application 通过本域 port 访问其他业务域', () {
      final violations = <_Violation>[];
      for (final file in _dartFiles('lib/application/intake')) {
        for (final importPath in _dependencyPaths(file)) {
          final target = _libPathForImport(file, importPath);
          if (target != null &&
              target.startsWith('application/') &&
              !target.startsWith('application/intake/') &&
              !target.startsWith('application/shared/')) {
            violations.add(
              _Violation(
                file,
                importPath,
                'intake application 必须通过本域 port 跨域协作',
              ),
            );
          }
        }
      }
      _assertClean(violations);
    });

    test('application facade 不转导 domain service 或 port', () {
      final violations = <_Violation>[];
      for (final file in _dartFiles('lib/application')) {
        if (!file.path.endsWith('_api.dart')) continue;
        for (final exportPath in _dependencyPaths(file, exportsOnly: true)) {
          final target = _libPathForImport(file, exportPath);
          if (target == null) continue;
          if (RegExp(
            r'^domain/[^/]+/(?:[^/]+/)*(service|port)/',
          ).hasMatch(target)) {
            violations.add(
              _Violation(
                file,
                exportPath,
                'application facade 不能转导 domain service 或 port',
              ),
            );
          }
        }
      }
      _assertClean(violations);
    });

    test('feature provider 不直接读取 repository provider', () {
      final violations = <_Violation>[];
      final repositoryProviderPattern = RegExp(
        r'\b[A-Za-z0-9_]+RepositoryProvider\b',
      );
      for (final file in _dartFiles('lib/feature')) {
        if (!file.path.replaceAll('\\', '/').contains('/provider/')) continue;
        final content = file.readAsStringSync();
        for (final match in repositoryProviderPattern.allMatches(content)) {
          violations.add(
            _Violation(
              file,
              match.group(0)!,
              'feature provider 必须通过 application query 获取业务事实',
            ),
          );
        }
      }
      _assertClean(violations);
    });

    test('合同指标 query 不依赖实际还款事实', () {
      final file = File(
        'lib/application/credit/installment/query/contract_metrics_query.dart',
      );
      final violations = <_Violation>[];
      for (final importPath in _dependencyPaths(file)) {
        final target = _libPathForImport(file, importPath);
        if (target == 'domain/credit/port/repayment_repository.dart' ||
            target == 'domain/credit/entity/repayment.dart') {
          violations.add(_Violation(file, importPath, '合同指标只依赖合同与计划现金流'));
        }
      }
      _assertClean(violations);
    });
  });
}

Iterable<_Violation> _uiBoundaryViolations(
  File file,
  Iterable<_Dependency> dependencies,
) sync* {
  const uiPackages = [
    'package:flutter/',
    'package:fl_chart/',
    'package:remixicon/',
  ];
  const nonUiLayers = {
    'core',
    'shared',
    'domain',
    'application',
    'infrastructure',
  };
  final source = file.path.replaceAll('\\', '/');
  final layer = source.split('/')[1];
  for (final dependency in dependencies) {
    final path = dependency.path;
    final target = _libPathForImport(file, path);
    final isDesignSystem = target?.startsWith('design_system/') ?? false;
    if (layer == 'design_system') {
      if (!isDesignSystem &&
          !path.startsWith('dart:') &&
          !uiPackages.any(path.startsWith)) {
        yield _Violation(file, path, '设计系统只能依赖自身、Dart、Flutter 和选定的通用 UI 库');
      }
      continue;
    }
    if (isDesignSystem && nonUiLayers.contains(layer)) {
      yield _Violation(file, path, '$layer 不能依赖设计系统');
    }
    if (layer == 'showcase' ||
        target == null ||
        !target.startsWith('showcase/')) {
      continue;
    }
    final isDebugEntry =
        source == 'lib/app/router.dart' &&
        !dependency.isExport &&
        target == 'showcase/showcase_page.dart';
    if (!isDebugEntry) {
      yield _Violation(file, path, '只有调试路由可导入 Showcase 入口');
    }
  }
}

final _libRoot = Directory('lib').absolute.uri;

String? _libPathForImport(File file, String importPath) {
  const prefix = 'package:smartflow/';
  if (importPath.startsWith('dart:')) return null;
  if (importPath.startsWith('package:') && !importPath.startsWith(prefix)) {
    return null;
  }
  final resolved = importPath.startsWith(prefix)
      ? _libRoot.resolve(importPath.substring(prefix.length))
      : file.absolute.uri.resolve(importPath);
  if (!resolved.isScheme('file') || !resolved.path.startsWith(_libRoot.path)) {
    return null;
  }
  return Uri.decodeComponent(resolved.path.substring(_libRoot.path.length));
}

Iterable<File> _dartFiles(String path) sync* {
  final dir = Directory(path);
  if (!dir.existsSync()) return;
  for (final entity in dir.listSync(recursive: true)) {
    if (entity is! File) continue;
    if (!entity.path.endsWith('.dart')) continue;
    if (entity.path.endsWith('.g.dart')) continue;
    if (entity.path.endsWith('.freezed.dart')) continue;
    yield entity;
  }
}

typedef _Dependency = ({String path, bool isExport});

// 多条边界规则共用同一份解析结果，仅保留指令信息。
final _dependencyCache = <String, List<_Dependency>>{};

List<_Dependency> _dependencies(File file) => _dependencyCache.putIfAbsent(
  file.path,
  () => _parseDependencies(file, file.readAsStringSync()).toList(),
);

Iterable<_Dependency> _parseDependencies(File file, String source) sync* {
  final unit = parseString(content: source, path: file.path).unit;
  for (final directive in unit.directives.whereType<NamespaceDirective>()) {
    final isExport = directive is ExportDirective;
    yield (path: directive.uri.stringValue!, isExport: isExport);
    for (final configuration in directive.configurations) {
      yield (path: configuration.uri.stringValue!, isExport: isExport);
    }
  }
}

Iterable<String> _dependencyPaths(File file, {bool exportsOnly = false}) sync* {
  for (final dependency in _dependencies(file)) {
    if (!exportsOnly || dependency.isExport) yield dependency.path;
  }
}

class _Violation {
  _Violation(this.file, this.importPath, this.reason);

  final File file;
  final String importPath;
  final String reason;

  @override
  String toString() => '  x ${file.path}\n    "$importPath"\n    -> $reason';
}

void _assertClean(List<_Violation> violations) {
  if (violations.isEmpty) return;
  final detail = violations.map((_Violation v) => v.toString()).join('\n');
  fail('发现 ${violations.length} 处 import / export 越界：\n$detail');
}
