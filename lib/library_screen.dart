import 'package:flutter/material.dart';
import 'book_list_screen.dart';
import 'models.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
class LibraryScreen extends StatelessWidget {
  final Profession profession;
  final bool isDarkMode;

  const LibraryScreen({super.key, required this.profession, required this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    Color mainColor = isDarkMode ? Colors.white : Colors.black;
    Color bgColor = isDarkMode ? Colors.black : Colors.white;
    bool isEng = profession == Profession.engineer;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: Text(isEng ? "DIGITAL ARCHIVE" : "DİJİTAL KÜTÜPHANE",
            style: TextStyle(color: mainColor, fontFamily: isEng ? 'monospace' : null, letterSpacing: 2)),
        iconTheme: IconThemeData(color: mainColor),
      ),
      body: SingleChildScrollView(
        child:// LibraryScreen build metodu içinde SingleChildScrollView altına:
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSearchBar(mainColor),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Text("DISCOVER BY CATEGORY",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5)),
            ),
            _buildCategoryGrid(mainColor), // Grid burada çağrılıyor
          ],
        )
      ),
    );
  }
  Widget _buildCategoryGrid(Color mainColor) {
    return GridView.builder(
      shrinkWrap: true, // Scroll içinde scroll olduğu için gerekli
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // Yan yana 2 kart
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        childAspectRatio: 1.2, // Kartların genişlik/yükseklik oranı
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final cat = categories[index];
        return _buildCategoryCard(context,cat, mainColor);
      },
    );
  }

  Widget _buildCategoryCard(BuildContext context,LibraryCategory cat, Color mainColor) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: cat.colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: cat.colors[0].withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SubCategoryScreen(
                  parentTitle: cat.title,
                  themeColors: cat.colors,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(cat.icon, color: Colors.white, size: 40),
                const SizedBox(height: 12),
                Text(
                  cat.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildSearchBar(Color main) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: main.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
      ),
      child: TextField(
        style: TextStyle(color: main),
        decoration: InputDecoration(
          icon: Icon(Icons.search, color: main.withOpacity(0.5)),
          hintText: "Kitap veya makale ara...",
          hintStyle: TextStyle(color: main.withOpacity(0.3)),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildShelf(String title, List<Map<String, dynamic>> items, Color main) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Text(title, style: TextStyle(color: main, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 20),
            itemCount: items.length,
            itemBuilder: (context, index) => _buildBookCard(context, classicsShelf[index], main),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildBookCard(BuildContext context, LibraryBook book, Color main) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LibraryViewer(book: book, isDarkMode: isDarkMode),
          ),
        );
      },
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: main.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: main.withOpacity(0.2)),
              ),
              child: Center(child: Icon(book.icon, color: main.withOpacity(0.6), size: 40)),
            ),
            const SizedBox(height: 8),
            Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: main, fontSize: 12, fontWeight: FontWeight.bold)),
            Text(book.author, style: TextStyle(color: main.withOpacity(0.5), fontSize: 10)),
          ],
        ),
      ),
    );
  }
}
// library_screen.dart içine veya yanına ekle
class LibraryBook {
  final String title;
  final String author;
  final String url;
  final IconData icon;
  final bool isAsset;
  final String subCategory; // Yeni alan

  LibraryBook({
    required this.title,
    required this.author,
    required this.url,
    this.icon = Icons.book,
    required this.isAsset,
    this.subCategory = "Classics", // Varsayılan değer
  });
}
final Map<String, List<String>> allSubCategories = {
  "Literature": [
    "Adventure", "American Literature", "British Literature", "French Literature",
    "German Literature", "Russian Literature", "Classics", "Biographies",
    "Novels", "Short Stories", "Poetry", "Plays/Films/Dramas", "Romance",
    "Sci-Fi & Fantasy", "Crime/Mystery", "Mythology/Folklore", "Humour", "Young Adult", "Other"
  ],
  "Science & Tech": [
    "Engineering & Tech", "Mathematics", "Physics", "Chemistry/Biochemistry",
    "Biology", "Earth/Agricultural", "Research & Stats", "Information Systems", "Environmental Issues"
  ],
  "History": [
    "American", "British", "European", "Ancient", "Medieval", "Early Modern",
    "Modern (1750+)", "Religious", "Royalty", "Warfare", "Schools & Uni", "Other",
    "Archaeology & Anthropology"
  ],
  "Social Sciences": [
    "Business/Management", "Economics", "Law & Criminology", "Gender Studies",
    "Psychology", "Sociology", "Politics", "Family Relations", "Elderly Care"
  ],
  "Arts & Culture": [
    "Art", "Architecture", "Music", "Fashion", "Journalism/Media",
    "Language & Comm", "Essays/Letters/Speeches"
  ],
  "Religion & Philosophy": [
    "Religion/Spirituality", "Philosophy & Ethics"
  ],
  "Lifestyle": [
    "Cooking & Drinking", "Sports/Hobbies", "How To ...", "Travel Writing",
    "Nature/Gardening/Animals", "Sexuality & Erotica"
  ],
  "Health": [
    "Health & Medicine", "Drugs/Alcohol/Pharmacology", "Nutrition"
  ],
  "Reference": [
    "Encyclopedias/Dictionaries", "Teaching & Education", "Reports/Proceedings", "Journals"
  ],
};
// Örnek Klasikler Listesi (Project Gutenberg Linkleri ile)
final List<LibraryBook> classicsShelf = [

  LibraryBook(
      title: "Araba Sevdası",
      author: "Recaizade Mahmut Ekrem",
      url: "https://www.ktb.gov.tr/Eklenti/43465,arabasevdasipdf.pdf?0", isAsset: false,
  ),
  LibraryBook(
      title: "Mai ve Siyah",
      author: "Halid Ziya Uşaklıgil",
      url: "https://www.ktb.gov.tr/Eklenti/43486,maivesiyahpdf.pdf?0", isAsset: false,
  ),
];

class LibraryViewer extends StatelessWidget {
  final LibraryBook book;
  final bool isDarkMode;

  LibraryViewer({super.key, required this.book, required this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(book.title)),
      // ŞARTLI OKUMA:
      body: book.isAsset
          ? SfPdfViewer.asset(book.url) // İçeriden oku
          : SfPdfViewer.network(book.url), // İnternetten oku
    );
  }
}
class LibraryCategory {
  final String title;
  final IconData icon;
  final List<Color> colors;

  LibraryCategory({required this.title, required this.icon, required this.colors});
}

// Kategorilerin listesi
final List<LibraryCategory> categories = [
  LibraryCategory(title: "Literature", icon: Icons.auto_stories, colors: [Colors.blue, Colors.blue.shade900]),
  LibraryCategory(title: "Science & Tech", icon: Icons.biotech, colors: [Colors.teal, Colors.teal.shade900]),
  LibraryCategory(title: "History", icon: Icons.history_edu, colors: [Colors.brown, Colors.brown.shade900]),
  LibraryCategory(title: "Social Sciences", icon: Icons.public, colors: [Colors.deepOrange, Colors.deepOrange.shade900]),
  LibraryCategory(title: "Arts & Culture", icon: Icons.palette, colors: [Colors.purple, Colors.purple.shade900]),
  LibraryCategory(title: "Philosophy", icon: Icons.psychology, colors: [Colors.indigo, Colors.indigo.shade900]),
  LibraryCategory(title: "Lifestyle", icon: Icons.fitness_center, colors: [Colors.green, Colors.green.shade900]),
  LibraryCategory(title: "Health", icon: Icons.medical_services, colors: [Colors.red, Colors.red.shade900]),
  LibraryCategory(title: "Reference", icon: Icons.menu_book, colors: [Colors.blueGrey, Colors.blueGrey.shade900]),
];
class SubCategoryScreen extends StatelessWidget {
  final String parentTitle;
  final List<Color> themeColors;

  const SubCategoryScreen({required this.parentTitle, required this.themeColors});

  @override
  Widget build(BuildContext context) {
    final List<String> subCats = allSubCategories[parentTitle] ?? [];
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [themeColors[0].withOpacity(0.8), Colors.black],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: CustomScrollView(
          slivers: [
            // Havalı bir başlık alanı
            SliverAppBar(
              expandedHeight: 150,
              backgroundColor: Colors.transparent,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(parentTitle.toUpperCase(),
                    style: const TextStyle(letterSpacing: 3, fontWeight: FontWeight.bold)),
                centerTitle: true,
              ),
            ),
            // Alt Kategoriler Grid'i
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.8, // Kartları daha ince ve zarif yapar
                ),
                delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildSubCatItem(context, subCats[index]),
                  childCount: subCats.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubCatItem(BuildContext context, String title) {
    return GestureDetector(
      onTap: () {
        // Tıklanan alt kategoriye göre kitap listesi sayfasına git
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BookListScreen(subCategoryTitle: title),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}