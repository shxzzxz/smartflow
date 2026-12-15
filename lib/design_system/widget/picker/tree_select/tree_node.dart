/// A recursive presentation node. [key] must be stable and unique in the tree.
///
/// [data] belongs to the consumer; tree widgets never inspect its fields.
class TreeNode<T> {
  const TreeNode({
    required this.key,
    required this.label,
    required this.data,
    this.children = const [],
  });

  final Object key;
  final String label;
  final T data;
  final List<TreeNode<T>> children;
}
