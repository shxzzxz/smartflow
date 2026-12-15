import 'package:flutter/material.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/feature/book/widget/book_picker.dart';

class BookPickerPreview extends StatefulWidget {
  const BookPickerPreview({super.key});

  @override
  State<BookPickerPreview> createState() => _BookPickerPreviewState();
}

class _BookPickerPreviewState extends State<BookPickerPreview> {
  String? _bookId = Book.dailyId;
  final _books = [
    Book(id: Book.dailyId, name: Book.dailyName),
    Book(id: 'travel', name: '旅行账本'),
  ];

  @override
  Widget build(BuildContext context) => BookPickerButton(
    books: _books,
    bookId: _bookId,
    onChanged: (value) => setState(() => _bookId = value),
    onCreateBook: () => showcaseMessage(context, '新建账本'),
    onManageBooks: () => showcaseMessage(context, '账本管理'),
  );
}
