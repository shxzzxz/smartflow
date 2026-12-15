import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'motion_preview.dart';
import '../basic/display/surface_material_preview.dart';
import 'package:smartflow/design_system/showcase/example/foundation/color_semantics_preview.dart';
import 'package:smartflow/design_system/showcase/example/foundation/radius_preview.dart';
import 'package:smartflow/design_system/showcase/example/foundation/spacing_preview.dart';
import 'package:smartflow/design_system/showcase/example/foundation/typography_preview.dart';

final foundationExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'motion',
    category: '视觉规范',
    title: '动效',
    componentNames: 'AppMotion',
    keywords: ['动画', '时长', '过渡', '减少动画'],
    description: '使用统一时长与曲线，并响应系统减少动画设置。',
    previewBuilder: (_) => const MotionPreview(),
  ),
  ShowcaseExample(
    id: 'elevation',
    category: '视觉规范',
    title: '阴影',
    componentNames: 'AppElevation',
    keywords: ['阴影', '表面', '层级'],
    description: '展示已有表面阴影与对应 token。',
    previewBuilder: (_) => const SurfaceMaterialPreview(kind: 'elevation'),
  ),
  ShowcaseExample(
    id: 'colorSemantics',
    category: '视觉规范',
    title: '色彩语义',
    componentNames: 'ColorScheme / AppThemeExtension',
    keywords: ['颜色', '主题', '状态色'],
    description: '颜色、主题、状态色的呈现与交互。',
    previewBuilder: (_) => const ColorSemanticsPreview(),
  ),
  ShowcaseExample(
    id: 'typography',
    category: '视觉规范',
    title: '字体层级',
    componentNames: 'AppTextStyles',
    keywords: ['字体', '标题', '正文'],
    description: '字体、标题、正文的呈现与交互。',
    previewBuilder: (_) => const TypographyPreview(),
  ),
  ShowcaseExample(
    id: 'spacing',
    category: '视觉规范',
    title: '间距',
    componentNames: 'AppSpacing',
    keywords: ['间距', '尺寸'],
    description: '间距、尺寸的呈现与交互。',
    previewBuilder: (_) => const SpacingPreview(),
  ),
  ShowcaseExample(
    id: 'radius',
    category: '视觉规范',
    title: '圆角',
    componentNames: 'AppRadius',
    keywords: ['圆角', '尺寸'],
    description: '圆角、尺寸的呈现与交互。',
    previewBuilder: (_) => const RadiusPreview(),
  ),
];
