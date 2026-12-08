# 持久化与版本演进契约

本文件定义 SmartFlow 数据库 schema、逻辑备份和交易导入接口的兼容、变更与验证规则，也是当前兼容基线的权威来源。基线的可执行常量集中在 [`PersistenceBaseline`](../../lib/core/persistence/persistence_baseline.dart)；当前实现版本仍分别以 `AppDatabase.schemaVersion` 和 `BackupManifest.currentBackupSchemaVersion` 为准。

## 当前基线

| 项目 | 当前基线 | 权威定义 |
| --- | --- | --- |
| 基线起始应用版本 | `0.9.5-dev.1` | `PersistenceBaseline.appVersion` |
| 数据库 schema | v60 | `PersistenceBaseline.databaseSchemaVersion` |
| 备份 format | 3 | `PersistenceBaseline.backupFormatVersion` |
| 备份逻辑契约 | `backupSchemaVersion` 9 | `PersistenceBaseline.backupSchemaVersion` |

基线是随发布边界调整的兼容状态，不属于稳定的架构决策。调整基线时同步更新 `PersistenceBaseline`、本表、结构快照、生成迁移与测试，并删除不再承诺兼容的旧链路；不要求为每次基线调整新增或修改 ADR。ADR 只记录长期有效的兼容原则和取舍，[ADR-0021](../adr/0021-发布前持久化基线契约.md) 仅作为历史背景。

当前实现数据库 schema 为 v71，备份 format 为 4，逻辑备份契约为 `backupSchemaVersion` 21；上表仍定义最低兼容基线。

数据库 v70→v71 和逻辑备份 v20→v21 将既有单币数据一次转换为完整多币种契约：账户、摊销计划、交易、交易分项与分录标记为 CNY；交易、交易分项与分录以原最小单位金额回填本位币金额；每笔交易写入独立入账汇率 `CNY=1`。保险金额按旧版录入口径补记 CNY，空金额保持空币种，零金额也记录币种；所有金额整数和账户余额保留原值，不重放分录或重算余额。新备份保留原币、本位币金额及精确汇率；本位币或精度不一致的备份不能恢复。

数据库 v70→v71 同时将既有数据的本位币 CNY 写入 `app_metadata` 的 `ledger.base_currency`，上述转换在同一事务内完成。新建数据库直接创建最终结构并初始化该元数据，运行时只读；启动加载成功后装配本位币依赖。业务金额的还原、过账校验与备份 manifest 使用同一账务配置，恢复不覆盖本位币；配置缺失或无效时拒绝加载，不以默认币种解释既有金额。每项保险金额保存自身币种，写入与恢复时金额和币种成对出现。

## 支持范围

- 新建数据库：直接创建最新版本完整 schema。
- 已有数据库：从首个受支持基线到最新版本，通过固定的相邻单步迁移升级。低于基线的数据库明确拒绝打开。
- 备份恢复：接受受支持的 `formatVersion` 且 `backupSchemaVersion` 位于 `BackupManifest.minimumSupportedBackupSchemaVersion..BackupManifest.currentBackupSchemaVersion` 的备份；恢复前逐级升级到最新逻辑契约，再执行数据契约与存储兼容检查和恢复。
- 备份中的数据库 `schemaVersion` 只记录导出环境，不参与兼容判断。
- 交易导入：账户与分类目标统一使用 `ImportTargetDescriptor`，不使用粗粒度兼容 `kind`。

`drift_schemas/` 保留首个基线到最新版本的结构快照，其中 `drift_schema_v60.json` 是首个受支持基线。

## 数据库变更流程

1. 修改 Drift 表定义，并把 `AppDatabase.schemaVersion` 增加 1。
2. 只新增本版本到下一版本的固定步骤，不改写已有步骤。
3. 迁移回调使用对应版本的 schema，不读取当前 `AppDatabase` 表 getter。
4. 迁移代码不得导入当前领域实体或依赖当前枚举穷举。
5. 使用 Drift 导出新版本快照：

```powershell
fvm dart run drift_dev schema dump lib/infrastructure/database/app_database.dart drift_schemas/
```

6. 生成步骤辅助代码：

```powershell
fvm dart run drift_dev schema steps drift_schemas/ lib/infrastructure/database/migration/schema_versions.dart
```

7. 生成旧版本测试数据库：

```powershell
fvm dart run drift_dev schema generate drift_schemas/ test/generated_migrations/
```

8. 使用 `SchemaVerifier.startAt(from)` 和 `migrateAndValidate(db, to)` 验证结构，并补充关键数据断言。

## 测试边界

- 每个相邻版本至少有一个单步迁移测试。
- 数据转换测试只覆盖会产生业务语义变化的高风险版本。
- 完整链路只验证最早支持版本到最新版，以及少量历史高风险起点，不穷举所有版本组合。
- 迁移失败必须验证事务回滚和原数据库版本不变。

## 枚举与 wire code

- `textEnum` 或备份中的既有文本值从 v60 起视为稳定的持久化 code。
- 重命名领域枚举时，默认保持 wire code 不变。
- 确实需要改变 wire code 时，新增显式数据库迁移或备份格式迁移，并增加旧 code 的恢复测试。
- 不使用 `intEnum` 序号承诺持久化身份，避免枚举插入或重排造成静默错读。
- 当前备份枚举字段校验复用存储采用的领域映射：`textEnum` 使用 `.name`，显式 code 枚举使用 `.code`，不另写一份合法取值列表。字段名与对应枚举、可空性集中定义；编码检查在历史迁移之后、存储行转换之前执行，跨字段业务约束由所属业务域维护。
- 当前逻辑表名称与包内分区集中定义，导出、校验和恢复共用；历史迁移保留当时固定的表名、字段名与 wire code。

## 备份格式变更

商业保单只保留统一除外责任。数据库 v65→v66 在固定迁移中将既往症与除外责任的非空文本按换行合并，完全相同的内容只保留一份，并移除 `pre_existing_condition_description` 列。逻辑备份 v15→v16 在恢复升级时执行同样的转换，并移除 `preExistingConditionDescription` 字段。转换只发生在版本升级步骤，模型、存储和日常读写均只使用 `exclusionsDescription`。

成员头像使用内置人物图片标识。数据库 v66→v67 与逻辑备份 v16→v17 将六种旧颜色头像按关系和性别转换：父母对应 `father` / `mother`，子女对应 `son` / `daughter`，其他关系对应 `male` / `female`；性别未知统一使用 `male`。已有的人物头像标识原样保留，日常编辑不重新匹配头像。

- `formatVersion` 表示包结构、manifest 和文件组织方式；`backupSchemaVersion` 表示业务表、字段和 wire code 组成的逻辑数据契约。
- 备份恢复接受 `BackupManifest.minimumSupportedBackupSchemaVersion..BackupManifest.currentBackupSchemaVersion`，恢复前逐级应用固定的相邻版本迁移。
- 数据库 schema 单独增加时不修改 `backupSchemaVersion`，因此使用相同逻辑契约的旧数据库备份可以由新数据库恢复。
- 新增、删除、重命名导出表或字段，或者改变 wire code 时，提高 `BackupManifest.currentBackupSchemaVersion`。
- 提高备份版本时，为每个相邻版本增加不可变的 `vN -> vN+1` 数据迁移，把旧备份转换为当前快照后再执行数据契约与存储兼容检查和恢复。
- 最新解析器只处理当前 `backupSchemaVersion`；历史迁移步骤保留固定旧字段和 wire code 的处理规则，不导入当前领域实体或 `AppDatabase` 表定义。
- 包结构发生变化时使用 `formatVersion`，不得通过提高 `backupSchemaVersion` 代替文件格式迁移。
- format 4 通过 `assetFiles` 描述数据库之外的逻辑资源；当前用于用户图标清单和 PNG 文件。format 3 备份继续可读，并视为不包含逻辑资源。

数据库 v67→v68 新增账本表和非空交易账本引用，将已有交易归入内置日常账本。逻辑备份 v17→v18 补充日常账本并为旧交易填写账本引用；旧版本备份不要求包含账本文件，当前版本必须包含账本文件，并按存储契约解析交易的账本标识。备份导出全部账本，不使用当前账本筛选。

数据库 v68→v69 新增分析域的 `asset_views` 表并补充内置视图，逻辑备份 v18→v19 补充对应配置。

数据库 v69→v70 与逻辑备份 v19→v20 将全局账户分组、账户归组和排序复制到各资产视图；内置视图以“默认”为名称，并保存升级时已有的资产负债账户范围。视图配置使用有序账户范围、分组列表与视图内归组关系，移除分组块字段、全局分组表和账户分组字段；账户表的排序字段仅用于收入、支出分类。引用关系不建立数据库外键，既有失效账户范围项可保留并在查询中跳过。旧自定义视图与“默认”重名时追加序号，保留原视图身份和配置。

## 备份恢复流程

逻辑备份按明确的表、字段和稳定编码保存业务域已经持久化的事实、可迁移用户偏好及用户资源。数据管理域信任来源数据，负责按约定范围保存和恢复状态；业务规则、引用关系与账务一致性由所属业务域维护。导出读取一致快照并编码，恢复按逻辑数据契约还原快照。

ZIP 适配只负责选取、读取和保存备份包，逻辑备份用例负责导出、准备恢复与提交恢复。文件数量、单文件大小和总大小在 ZIP 导入与导出两侧使用相同限制，权威定义位于 `BackupZipCodec`。

自动备份复用同一逻辑导出和 ZIP 编解码。自动通道仅维护所选目录的专用子目录与自身文件标识，临时写入文件不进入历史，完成写入校验后发布正式文件；手动文件不参与自动通道的计数或清理。自动备份成功时间与待重试清理状态持久化在 `app_metadata` 的 `backup.automatic.state`，目录授权与规则同属本机状态，位于可迁移的 `settings.*` 命名空间之外。重建应用绑定时沿用自动备份的串行执行协调器，防止新旧任务实例同时执行同一到期备份。

恢复准备完成文件完整性检查、固定相邻版本迁移、字段编码与偏好范围检查，以及当前存储行转换和完整目标快照的临时数据库预演。偏好只接受 `settings.*` 下的字符串值，业务字段使用存储采用的解析与约束。读取当前快照并计算差异后，仅为发生变化的图标资源创建暂存目录。准备结果持有不可变数据与差异摘要，确认后直接提交该结果；取消时清理暂存资源。当前逻辑表的存储绑定共用于读取、转换与写入，差异按各表的主键比较；历史版本的表成员保持固定。

恢复确认对应准备时的当前数据与资源快照。提交前在共享数据库事务内重新核对当前快照，发生变化时要求重新确认，保持当前数据。确认与提交始终以实际存储快照为依据。

正式恢复只替换差异摘要中发生变化的逻辑表：先删除所选表的全部记录，再批量插入该表已准备好的备份记录，主键、引用、金额和时间沿用备份值。偏好有差异时整体替换 `settings.*` 命名空间；图标有差异时切换到已暂存的目录。一致的表、偏好和图标保持原状，恢复后的备份范围内状态与完整目标快照一致。

账务数据、可迁移偏好和当前图标目录版本在同一个 application 事务中提交。图标文件先写入独立目录，当前目录由 `app_metadata` 的内部资源标记选择，标记不进入可迁移偏好。提交前原目录保持有效；事务失败时目录选择随数据库一起回滚。原目录在成功提交后清理，取消或失败时清理暂存目录；清理失败不撤销已提交结果。

图标上传、删除、快照读取和恢复提交共用资源串行队列。恢复持有该队列直到事务结束，普通数据库写入由共享连接的事务机制排队。

## 交易导入接口

- `ImportTargetDescriptor` 是导入目标名称、能力和账户画像的唯一契约。
- 交易导入只使用 `ImportTargetDescriptor`，不增加粗粒度类型或静默回退字段。
- 外部来源文件格式、来源字段兼容和指纹算法版本保持在导入来源边界内，与 SmartFlow 数据库版本独立演进。
