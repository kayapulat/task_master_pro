import 'package:flutter/material.dart';

import 'library_screen.dart';

class BookListScreen extends StatelessWidget {
  final String subCategoryTitle;

  const BookListScreen({super.key, required this.subCategoryTitle});

  @override
  Widget build(BuildContext context) {
    // Burada normalde classicsShelf listesini filtreleriz:
    // final filteredBooks = classicsShelf.where((b) => b.subCategory == subCategoryTitle).toList();

    return Scaffold(
      appBar: AppBar(title: Text(subCategoryTitle)),
      body: ListView.builder(
        itemCount: classicsShelf.length, // Şimdilik tüm listeyi gösterelim
        itemBuilder: (context, index) {
          final book = classicsShelf[index];
          return ListTile(
            leading: const Icon(Icons.book),
            title: Text(book.title),
            subtitle: Text(book.author),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => LibraryViewer(book: book, isDarkMode: true),
                ),
              );
            },
          );
        },
      ),
    );
  }
}