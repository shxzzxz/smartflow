import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'package:smartflow/showcase/example/business/identity/account_endpoint_preview.dart';
import 'package:smartflow/showcase/example/business/identity/business_icons_preview.dart';
import 'package:smartflow/showcase/example/business/identity/transaction_badges_preview.dart';

final identityExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'transactionBadges',
    category: '业务标识',
    title: '交易标注',
    componentNames: 'TagBadge / CounterpartyBadge',
    keywords: ['标签', '对手方', '长文案'],
    description: '在紧凑空间内展示标签与对手方名称。',
    previewBuilder: (_) => const TransactionBadgesPreview(),
  ),
  ShowcaseExample(
    id: 'businessIcons',
    category: '业务标识',
    title: '图标展示',
    componentNames: 'BusinessIcon / BusinessIconBubble / CategoryAvatar',
    keywords: ['图标', '气泡', '分类', '账户'],
    description: '图标、气泡、分类的呈现与交互。',
    previewBuilder: (_) => const BusinessIconsPreview(),
  ),
  ShowcaseExample(
    id: 'accountEndpoint',
    category: '业务标识',
    title: '账户端点',
    componentNames: 'AccountEndpointView',
    keywords: ['账户', '图标', '流向'],
    description: '账户、图标、流向的呈现与交互。',
    previewBuilder: (_) => const AccountEndpointPreview(),
  ),
];
