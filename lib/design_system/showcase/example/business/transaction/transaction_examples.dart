import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_amount_panel_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_day_card_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_feed_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_progress_badges_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_rows_preview.dart';

final transactionsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'transactionAmountPanel',
    category: '交易展示与录入',
    title: '交易金额面板',
    componentNames: 'TransactionAmountInput',
    keywords: ['金额', '备注', '面板', '支出'],
    description: '金额、备注、面板的呈现与交互。',
    previewBuilder: (_) => const TransactionAmountPanelPreview(),
  ),
  ShowcaseExample(
    id: 'transactionRows',
    category: '交易展示与录入',
    title: '交易行',
    componentNames: 'TransactionRow',
    keywords: ['交易', '列表', '收入', '支出'],
    description: '交易、列表、收入的呈现与交互。',
    previewBuilder: (_) => const TransactionRowsPreview(),
  ),
  ShowcaseExample(
    id: 'transactionProgressBadges',
    category: '交易展示与录入',
    title: '交易进度徽章',
    componentNames: 'TransactionProgressBadges',
    keywords: ['徽章', '退款', '报销', '聚合'],
    description: '徽章、退款、报销的呈现与交互。',
    previewBuilder: (_) => const TransactionProgressBadgesPreview(),
  ),
  ShowcaseExample(
    id: 'transactionDayCard',
    category: '交易展示与录入',
    title: '交易日卡片',
    componentNames: 'TransactionDayCard',
    keywords: ['交易', '日分组', '汇总', '列表'],
    description: '交易、日分组、汇总的呈现与交互。',
    previewBuilder: (_) => const TransactionDayCardPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'transactionFeed',
    category: '交易展示与录入',
    title: '交易 Feed',
    componentNames: 'TransactionFeedScrollView / EmptyTransactionCard',
    keywords: ['交易', '滚动', '分页', '加载', '错误'],
    description: '交易、滚动、分页的呈现与交互。',
    previewBuilder: (_) => const TransactionFeedPreview(),
  ),
];
