# 分层、目录与导入边界

本文档定义 SmartFlow 的工程分层、目录模板、事务边界、Drift 单库规则和 import 边界。

## 分层职责

### application

application 是**用例编排层**，不是某个业务域的附属实现细节。

职责：

- 表达一个具体用户用例。
- 编排一个或多个领域。
- 控制事务边界。
- 调用 domain service / aggregate / port。
- 定义并组装查询 read model、query scope 与响应式查询投影。
- 返回 UI 或其它调用方需要的结果 DTO。

排除：

- 不承载领域不变量。
- 不直接依赖兄弟域 application；跨域能力通过消费域 domain port 表达，由 infrastructure adapter 调用提供域 application facade。
- 不直接依赖 Drift / SQL 实现；纯读侧通过 application query interface 由 infrastructure 提供实现。

### domain

domain 负责领域规则与不变量。判断标准：

```text
如果规则被破坏会让记账数学错、借贷不平、余额错算、状态机非法跃迁，归 domain。
如果只是流程编排、事务控制、数据刷新、页面展示、调用顺序，归 application 或 feature。
```

domain service / aggregate 可以依赖**本领域定义的 ports** 获取领域事实。不要把“domain 不依赖 infrastructure 实现”误解为“domain 不能获取领域事实”。

例如复杂账务原语所需事实属于账务领域知识：

- 退款需要父交易、原分录结构、已退款总额。
- 垫付结清需要垫付交易、已到账总额、剩余应收与分类总额事实。
- 转账和还款由账务核心解析利息 / 手续费 / 优惠等系统科目；业务域只传递已确定金额和参与账户。
- 更正 / 冲销需要原交易详情和分录结构。

这些事实应由 `domain/ledger` 的领域服务通过 `domain/ledger/port` 获取，或由账务领域明确声明为上下文对象；不要让 `credit` / import / UI 等调用方复制账务事实加载规则。

### infrastructure

infrastructure 实现 port 与 query interfaces，不承载业务决策。

职责：

- Drift repository / query source 实现。
- SQL 表达式与 mapper。
- application query interface 的 Drift / SQL 实现。
- RPC / 文件 / 平台能力实现。
- 消费域跨域 port adapter；adapter 可调用提供域 application facade，并负责语义转换。
- 数据库事务执行器实现。

排除：

- 不解释业务原语。
- 不编码业务流程字面量。
- 不让兄弟业务域直接调用自己的实现类。

### feature

`feature/` 按页面与用户工作流组织。UI 不强行归属到 DDD 业务域。

例如：

- `home` 可能消费账务、预算、信贷摘要。
- `calendar` 可能消费交易、还款计划和预算。
- `transaction` 是账务入口，但交易相关页面可能通过页面级 ViewModel 把页面事件分发到信贷等其它业务域 application service。

## 业务域与角色

金融数据是共享查询能力，不是独立业务域。`application/shared/financial_data/` 提供按口径查询和刷新公共数据的入口；真实的报价来源与本次读取方式（本地或在线）分别记录。指定来源时不换源、不采纳查询结果；指定本地时不联网。各在线来源共用请求客户端，按上游配额分别排队与退避，一次查询的排队、分页和补查共用时间预算。公共参考利率历史纳入逻辑备份，合同采用的利率及重定价规则仍归信贷。

行情查询区分产品名称、沪深指定交易日最新成交价、截至指定日期的正式不复权收盘价，以及基金单位净值。报价保留实际成交时间或有效日期、币种与来源；同口径补查不改变报价类型。缺少成交价时是否采用收盘价，由估值调用方决定。批量结果按标的返回，区分确认无数据、无法确认和来源不支持。

汇率查询返回各币种最近的人民币中间价，统一表示每一单位外币对应多少人民币。手动和定时刷新共用入口；本地只缓存各币种最近的可替换快照，不进入逻辑备份。刷新不负责金额折算，也不修改交易、分录或合同中已经采用的数值。

业务域按领域语言命名，主要出现在 `domain/`、`application/`、`infrastructure/` 的层内目录。

| 业务域 | 角色 | 说明 |
| :--- | :--- | :--- |
| `ledger`（账务核心） | Shared Kernel | 账户、交易、分录、过账规则、账务流图原语；查询投影位于 application query side |
| `credit`（信贷） | 独立业务域 | 分期合同 / 计划 / 还款状态机；调用账务核心完成入账 |
| `orchestration`（交易编排） | 独立业务域 | AA／报销／代付等复杂交易场景、场景规则、编排实例与可选状态；调用账务核心原语 |
| `data_management`（数据管理） | 数据管理域 | 跨业务域用户数据和资源生命周期，包括导出、清理、备份、恢复与用户图标 |
| `intake`（录入） | 独立业务域 | 记账输入解释、确认或规则执行；来源导入维护来源映射、交易组、批次及撤销 |
| `analytics`（分析） | 薄业务域 / 查询域 | 资产视图配置与范围、视图内分组与排序、财务查询投影 |

重域使用完整分层：

```text
application/ledger + domain/ledger + infrastructure/ledger
application/credit + domain/credit + infrastructure/credit
```

`application/transaction_view` 是跨域读侧能力而不是业务域。`BusinessActivitySource` 是其内部编排 seam；consumer-side source adapter 位于 `application/transaction_view/business_activity/source/`，调用各业务域通用 application query。需要账务摘要的来源再调用通用账务查询，并在 adapter 中把业务域 read model 与账务核心已有事实映射为统一摘要。各业务域 application query 拥有业务活动分页、业务筛选、活动项角色和 scoped change stream，由本域 infrastructure 实现，但不依赖 `transaction_view`，也不为 transaction view 另造摘要投影。公共查询层只选择来源、合并结果、批量加载展示交易和装配统一读模型。

业务活动分页持续查询以完整页为刷新单位：变更来源监听启用来源的候选和完整投影依赖，application 在一次读取事务中完成候选、交易与摘要的一次性查询。Feature 直接消费页面流，不再追加分页成员内容订阅；交易详情仍可使用当前活动集合的有界内容监听。依赖集合随读取路径同步维护，不监听未参与查询的业务表。取舍和契约见 [ADR-0037](../adr/0037-业务活动分页按完整快照刷新.md)。

薄域允许先保持轻量结构；当长出复杂不变量、状态机或跨用例规则，再拆完整分层。

## 目录结构模板

业务域可以在 `application/<domain>/` 根部提供 `<domain>_command_api.dart`、`<domain>_query_api.dart`、`<domain>_query_port_api.dart` 等窄 facade 文件，但 facade 文件名不进入目录模板。

```text
lib/
├── main.dart
├── app/                                  # MaterialApp、router、顶层 provider、bootstrap、依赖装配
├── core/                                 # 无业务语义、无 UI 的基础能力（money / time / result / errors / patch 等）
├── application/                          # 用例编排层
│   ├── <domain>/                         # ledger / credit ...
│   │   ├── task/                        # 本域时间驱动任务；调用域内用例
│   │   └── <capability>/                # account / category / transaction / metrics ...
│   │       ├── command/                 # 写用例 + command model；无写侧时可省略
│   │       │   └── port/                # 仅命令侧使用的 application port
│   │       ├── query/                   # 读用例 + query/read model
│   │       │   └── port/                # 纯读 application port；无 port 时可省略
│   │       └── port/                    # command/query 共用的能力级 application port
│   ├── transaction_view/                # 跨域用户交易读视图；不是业务域
│   │   ├── business_activity/query/     # 业务活动分页与活动摘要
│   │   ├── business_activity_item/query/ # 业务活动项及交易投影
│   │   └── transaction_feed/query/      # 交易明细视图语义封装
│   └── shared/                          # 事务执行抽象等 application 共享能力
│       └── task/                        # Task 定义、调度器、重试策略分别存放
├── domain/                               # 领域层：按业务域分子目录
│   ├── <domain>/
│   │   ├── entity/
│   │   ├── valobj/
│   │   ├── service/
│   │   └── port/
│   └── ...
├── infrastructure/                       # ports 实现与技术细节
│   ├── <domain>/
│   │   ├── repository/
│   │   ├── mapper/
│   │   └── sql/
│   └── database/                         # Drift 单库装配、tables、migrations、seed、数据库工具
├── feature/                              # 页面与 UI 状态编排
│   └── shared/                           # 跨 feature 的展示、组件和工作流
│       ├── presentation/                 # 共享展示模型与展示转换
│       ├── token/                        # 财务色与业务尺寸
│       ├── theme/                        # 应用主题组装、财务主题与业务排版
│       └── widget/                       # 公共业务组件
├── design_system/                        # 通用 token、主题与基础组件
├── showcase/                             # 调试模式下的组件示例与预览工具
├── shared/                               # 跨 feature / application 复用的项目级业务语义，不放领域不变量
└── l10n/
```

application 能力与端口规则：

- 能力目录按业务对象或稳定工作流命名，例如 `installment / repayment / transaction`；单个命令或页面动作不单独建立能力目录，其用例名称体现在文件名。
- `command / query` 是能力内部角色，不跨越能力边界。命令模型、app service 与写侧编排放在 `command/`；query、scope、read model 与查询服务放在 `query/`。
- 端口按使用侧放置：仅命令侧使用放 `command/port`，纯读侧使用放 `query/port`，命令和查询共用或跨本能力多个用例使用放能力根目录 `port`。
- 不新增 `service/` 目录。只服务单个用例的协调器放入对应 `command/` 或 `query/`，文件名说明其职责。
- `source/` 只用于顶层 `application/transaction_view` 的跨域来源适配；业务域自己的查询契约仍属于对应能力目录。
- 业务域提供给跨域视图的查询契约统一使用 `business_activity` 命名（目录、服务、read model、port 和类型）；`transaction_view` 仅作为顶层跨域应用目录名，不用于业务域契约。
- 薄域可以整体保持扁平；已采用完整结构的能力不应在能力根目录新增业务服务。读写接口尚未拆分的小型能力可以暂时保留 `<capability>/<capability>_app_service.dart`，但新增能力不得采用该形态。

feature 内部按需使用：

```text
feature/<feature>/
├── page/
├── widget/
├── provider/
├── view_model/
└── presentation/
```

## 组件与调试示例

以下约束同时适用于 `import` 和 `export`，相对路径与 `package:smartflow/` 路径按同一目标检查。模块划分的依据见 [ADR-0040](../adr/0040-设计系统与业务组件及调试示例的依赖边界.md)。

- `design_system/` 在仓库内只依赖自身。外部允许 `dart:`、`package:flutter/`、`package:fl_chart/` 和 `package:remixicon/`。新增通用 UI 库时同步核对依赖清单与边界测试。
- `core/`、`shared/`、`domain/`、`application/`、`infrastructure/` 均独立于设计系统和 Showcase。
- `feature/` 使用基础组件，公共业务组件由 `feature/shared/widget/` 提供。`showcase/` 可组合基础组件、公共业务组件和功能组件。两者均通过信贷 application facade 访问信贷用例与查询，禁止直接依赖领域 service、port 和基础设施。
- `showcase/` 之外，只有 `app/router.dart` 可以 `import` `showcase/showcase_page.dart`，并仅在 `kDebugMode` 下注册调试路由。入口的转导出及对示例内部文件的引用均禁止。

## 金额与录入币种

`Money` 的构造、解析和零值创建必须显式指定币种。领域对象与命令的币种来自业务输入、所属账户、合同或已有金额；页面默认录入币种只用于页面表单的初始化，不进入 `core / domain / application / infrastructure`。通用金额控件消费页面传入的币种，导入来源自行解释其格式约定中的金额币种。

分配求和只接受非空、同币种的集合；传入预期币种时，所有分项必须匹配。调用方根据业务语义处理空分配：没有对应业务操作时直接分支，确需零金额时使用已确定的业务币种构造。

## 事务与 Drift 单库

事务边界属于 application 用例。domain 不知道事务，infrastructure 只实现事务机制。

当前 `TransactionRunner` 可以作为 application 与 infrastructure 之间的事务抽象。目标规则：

```text
一个 application use case 拥有一个顶层事务边界。
消费域 application 不直接调用提供域 application，而是调用本域 domain port。
infrastructure adapter 可在该调用链内调用提供域 application facade；当前实现支持事务嵌套。
跨域用例在自己的事务内组合多个 domain service / ports。
```

跨域用例由最外层 application use case 拥有提交 / 回滚权。

`TransactionRunner` 只负责承接这个边界：

- 目标接口为 `Future<T> run<T>(Future<T> Function() body)`。
- 命令式业务失败抛内部异常，由底层事务机制自然回滚。
- 非业务异常由底层事务机制回滚后继续抛出，不转成业务失败。
- repository / service 不自行开启完整用例事务；事务只在 application 编排层收口。

过渡期代码中可能仍存在 repository / store 内部自行开启数据库事务的情况；这属于历史实现细节，不是目标边界。重构时应逐步收敛为 application 用例控制事务，infrastructure 写入方法参与当前调用链，不自行表达完整用例事务。

模块化不等于 Drift schema 分散化。以下能力必须保持应用级集中管理：

- `AppDatabase`
- `schemaVersion`
- migration strategy
- 表注册
- 内置数据初始化

集中位置：

```text
lib/infrastructure/database/app_database.dart
lib/infrastructure/database/database_provider.dart
lib/infrastructure/database/migration/*
lib/infrastructure/database/builtin_data.dart
lib/infrastructure/database/table/*
```

禁止把迁移版本号和 schema 管理拆进各业务域，避免迁移撞号和装配混乱。

## 录入域的来源导入边界

- 录入域的能力按稳定工作流组织；现有来源导入位于 `application/intake/import/`、`domain/intake/import/` 和 `infrastructure/intake/import/`。能力内部使用自己的模型与 ports，不把导入来源、批次或周期规则作为所有录入方式的必填字段。
- 每种外部导入来源拥有独立的 `domain/intake/import/source/<source>/` 模块，外部入口统一实现 `ImportSourceParser`；账单、资金流、解析单元和来源支持函数在该模块内部组织，不进入通用导入模型或工作流。
- 来源专用的文件读取策略位于 `infrastructure/intake/import/<source>/`。CSV / XLSX 等通用物理格式能力可以放在 `infrastructure/intake/import/`，但编码、前导区和表头定位等来源语义由对应来源 adapter 负责。
- 导入 Feature 通过 `application/intake/intake_import_api.dart` 使用应用用例和稳定值类型，不直接访问解析器、领域 ports 或基础设施。
- feature / application 必须显式传递 `ImportSource` 来选择 parser、文件选择和来源历史；不得在通用 ViewModel 或工作流中写死具体来源。
- `domain/*` 不依赖 `application/`、`infrastructure/`、`feature/`、`app/`、Drift、Riverpod。
- `domain/*` 不依赖 application query DTO / read model / scope filter。
- `application/*` 可以依赖一个或多个 `domain/*`；`application/<domain>/<capability>/query` 可定义纯读侧查询接口、查询参数与 read model。
- `application/transaction_view` 可以编排多个业务域的只读查询，但不拥有领域状态，也不向 `domain/*` 反向提供实现依赖。
- `application/transaction_view` 的本地详情查询先加载当前交易及其业务活动项交易投影；上层详情查询只在投影所属活动项角色为 `origin` 时加载 `BusinessActivity` 及其摘要。`followUp` 详情不加载活动摘要或业务模块。
- 业务活动页按业务活动分页；来源候选提供活动身份与明确的 `activityAt`，展示交易是可选的列表投影。内容流复用已选活动集合，分别订阅活动摘要和存在的展示交易，不重新解析活动身份。
- `application/transaction_view` 的 source adapter 只做业务域查询结果与账务核心已有事实到统一业务活动读模型的映射；业务筛选、活动项角色、业务事实和变更监听由所属业务域 application query 提供，不得复制账务聚合或为单一消费方定义专用摘要 DTO。
- 交易明细视图先取得账务核心的交易页，再按 owner 类型和业务活动 ID 批量请求命中交易的业务活动项交易投影；业务活动摘要按活动身份单独返回一次，`transaction_view` 不读取 owner 内部结构并自行判断交易含义。多项交易投影共享活动项身份时，整体业务操作以活动项为作用边界。
- 业务域活动项查询提供稳定 `itemKey` 与角色，`transaction_view` 负责映射活动身份并装配交易投影；活动项可以没有交易投影，交易身份不作为活动项的必填身份。
- 业务活动可以没有展示交易；分页、游标、筛选、监听和展示使用 `activityKey` 与 `activityAt`。业务活动读模型不根据展示交易推导活动身份、业务时间或 owner，也不要求二者一致。
- 业务域 application query 不得导入 `application/transaction_view` 的读模型或 source 接口。
- `infrastructure/*` 实现 `domain/*/port` 和 application query interfaces，可以依赖对应接口和模型。
- `feature/*` 可直接引用稳定的 domain 枚举和值类型；不得直接依赖 domain service / port 或 `infrastructure/*`，业务行为通过 application provider / use case / query 完成。
- application facade 不 export domain service / port；feature provider 不通过装配层 repository provider 执行领域规则。
- `shared/*` 可承载跨 feature / application 复用的项目级业务语义；不得依赖 `feature/*`，不得承载账务核心不变量。
- `domain/ledger` 不依赖 `domain/credit` 等兄弟业务域；轻量预算能力位于 ledger 内部。
- `domain/ledger` 不保存垫付场景、跟踪方式或状态；这些规则位于 `domain/orchestration`。
- 兄弟业务域之间如需组合，由消费域 application 编排本域 port；port adapter 位于消费域 infrastructure，并可调用提供域 application facade。
- 跨聚合状态同步由 application coordinator 加载聚合、调用实体行为并通过 aggregate repository 保存；禁止为局部更新方便在 port 暴露状态 patch。
