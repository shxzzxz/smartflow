import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'category_tree_select_preview.dart';
import 'book_picker_preview.dart';
import 'package:smartflow/showcase/example/business/object_picker/business_form_rows_preview.dart';
import 'package:smartflow/showcase/example/business/object_picker/category_grid_picker_preview.dart';
import 'package:smartflow/showcase/example/business/object_picker/category_picker_preview.dart';
import 'package:smartflow/showcase/example/business/object_picker/icon_catalog_picker_preview.dart';
import 'package:smartflow/showcase/example/business/object_picker/icon_choice_grid_preview.dart';
import 'transaction_pickers_preview.dart';
import 'package:smartflow/showcase/example/input/picker/region_picker/region_picker_preview.dart';

final objectPickersExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'regionPicker',
    category: '业务对象选择',
    title: '地区选择',
    componentNames: 'SfRegionPicker / SfCascader',
    keywords: ['地区', '省市区', '参保地区', '级联'],
    description: '按地区层级选择省市或省市区。',
    previewBuilder: (_) => const RegionPickerPreview(),
  ),
  ShowcaseExample(
    id: 'bookPicker',
    category: '业务对象选择',
    title: '账本选择',
    componentNames: 'BookPickerButton / pickBook',
    keywords: ['账本', '选择', '新建', '管理'],
    description: '消费方提供账本候选与工作流回调。',
    previewBuilder: (_) => const BookPickerPreview(),
  ),
  ShowcaseExample(
    id: 'transactionPickers',
    category: '业务对象选择',
    title: '标签与对手方',
    componentNames:
        'showTagMultiSelectSheet / showCounterpartySingleSelectSheet',
    keywords: ['标签', '对手方', '多选', '单选', '搜索', '新建'],
    description: '搜索或新建标签和对手方。新建项只在本次预览中可用。',
    previewBuilder: (_) => const TransactionPickersPreview(),
  ),
  ShowcaseExample(
    id: 'categoryTreeSelect',
    category: '业务对象选择',
    title: '分类树选择',
    componentNames: 'SfTreeSelect<Account> / BusinessIcon',
    keywords: ['分类', '树形', '业务适配', '图标'],
    description: '使用通用树节点与内容槽定制分类选择。',
    previewBuilder: (_) => const CategoryTreeSelectPreview(),
  ),
  ShowcaseExample(
    id: 'businessFormRows',
    category: '业务对象选择',
    title: '业务字段行',
    componentNames:
        'AccountPlainFormRow / SfSelectField.menu / '
        'ValueWithUnitPlainFormRow / AccountPickerSheet / showAccountPickerSheet',
    keywords: ['账户', '分组导航', '下拉', '单位', '选择', '底部弹层'],
    description: '账户、分组导航、下拉的呈现与交互。',
    previewBuilder: (_) => const BusinessFormRowsPreview(),
  ),
  ShowcaseExample(
    id: 'iconChoiceGrid',
    category: '业务对象选择',
    title: '图标选择网格',
    componentNames: 'IconChoiceGrid',
    keywords: ['图标', '选择', '网格'],
    description: '图标、选择、网格的呈现与交互。',
    previewBuilder: (_) => const IconChoiceGridPreview(),
  ),
  ShowcaseExample(
    id: 'iconCatalogPicker',
    category: '业务对象选择',
    title: '图标目录选择',
    componentNames: 'IconCatalogPicker',
    keywords: ['图标', '搜索', '分类', '账户'],
    description: '图标、搜索、分类的呈现与交互。',
    previewBuilder: (_) => const IconCatalogPickerPreview(),
  ),
  ShowcaseExample(
    id: 'categoryGridPicker',
    category: '业务对象选择',
    title: '分类网格选择',
    componentNames: 'CategoryGridPicker',
    keywords: ['分类', '选择', '网格', '子分类'],
    description: '分类、选择、网格的呈现与交互。',
    previewBuilder: (_) => const CategoryGridPickerPreview(),
  ),
  ShowcaseExample(
    id: 'categoryPicker',
    category: '业务对象选择',
    title: '分类分级单选',
    componentNames: 'CategoryPickerSheet',
    keywords: ['分类', '单选', '根分类', '子分类', '分级'],
    description: '分类、单选、根分类的呈现与交互。',
    previewBuilder: (_) => const CategoryPickerPreview(),
  ),
];
