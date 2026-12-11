import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String baseUrl = 'https://skycartplus.shop';
const Color royalBlue = Color(0xFF1746A2);

void main() {
  runApp(const SkyCartApp());
}

class SkyCartApp extends StatelessWidget {
  const SkyCartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkyCart Plus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: royalBlue,
          primary: royalBlue,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class ShopApi {
  static Future<List<dynamic>> getProducts({
    String search = '',
    int? category,
  }) async {
    final params = <String, String>{'per_page': '30'};
    if (search.isNotEmpty) params['search'] = search;
    if (category != null) params['category'] = category.toString();

    final uri = Uri.parse(
      '$baseUrl/wp-json/wc/store/v1/products',
    ).replace(queryParameters: params);

    final response = await http.get(uri).timeout(
      const Duration(seconds: 25),
    );

    if (response.statusCode != 200) {
      throw Exception('Products could not be loaded');
    }

    return jsonDecode(response.body) as List<dynamic>;
  }

  static Future<List<dynamic>> getCategories() async {
    final uri = Uri.parse(
      '$baseUrl/wp-json/wc/store/v1/products/categories',
    );

    final response = await http.get(uri).timeout(
      const Duration(seconds: 25),
    );

    if (response.statusCode != 200) {
      throw Exception('Categories could not be loaded');
    }

    return jsonDecode(response.body) as List<dynamic>;
  }
}

String productPrice(dynamic product) {
  final prices = product['prices'];
  if (prices == null) return 'দাম দেখুন';

  final raw = prices['price']?.toString() ?? '0';
  final minor = int.tryParse(
        prices['currency_minor_unit']?.toString() ?? '2',
      ) ??
      2;

  final value = (double.tryParse(raw) ?? 0) /
      (minor == 0 ? 1 : (minor == 1 ? 10 : 100));

  final symbol = prices['currency_symbol']?.toString() ?? '৳';
  return '$symbol${value.toStringAsFixed(minor)}';
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<dynamic> products = [];
  List<dynamic> categories = [];

  bool loading = true;
  String error = '';
  String search = '';
  int? selectedCategory;

  final searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadShop();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadShop() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final results = await Future.wait([
        ShopApi.getProducts(
          search: search,
          category: selectedCategory,
        ),
        ShopApi.getCategories(),
      ]);

      if (!mounted) return;

      setState(() {
        products = results[0];
        categories = results[1];
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'দুঃখিত! পণ্য লোড করা যাচ্ছে না।';
      });
    }
  }

  void searchProducts(String value) {
    search = value.trim();
    loadShop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'SkyCart Plus',
          style: TextStyle(
            color: royalBlue,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: loadShop,
            icon: const Icon(Icons.refresh, color: royalBlue),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadShop,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            TextField(
              controller: searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: searchProducts,
              decoration: InputDecoration(
                hintText: 'পণ্য খুঁজুন...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    searchController.clear();
                    searchProducts('');
                  },
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 22),

            const Text(
              'Featured Categories',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            if (categories.isNotEmpty)
              SizedBox(
                height: 43,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('সব পণ্য'),
                        selected: selectedCategory == null,
                        onSelected: (_) {
                          setState(() => selectedCategory = null);
                          loadShop();
                        },
                      ),
                    ),
                    ...categories.map((category) {
                      final id = category['id'] as int;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category['name'] ?? ''),
                          selected: selectedCategory == id,
                          onSelected: (_) {
                            setState(() => selectedCategory = id);
                            loadShop();
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),

            const SizedBox(height: 24),

            const Text(
              'Just For You',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            if (loading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(
                    color: royalBlue,
                  ),
                ),
              )
            else if (error.isNotEmpty)
              Center(
                child: Column(
                  children: [
                    Text(error),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: loadShop,
                      child: const Text('আবার চেষ্টা করুন'),
                    ),
                  ],
                ),
              )
            else if (products.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: Text('কোনো পণ্য পাওয়া যায়নি।'),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.66,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (context, index) {
                  final product = products[index];
                  return ProductCard(product: product);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final dynamic product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final images = product['images'] as List<dynamic>? ?? [];
    final imageUrl = images.isNotEmpty
        ? images[0]['src']?.toString() ?? ''
        : '';

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductPage(product: product),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: imageUrl.isEmpty
                    ? const Icon(Icons.image, size: 55)
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.image_not_supported),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name']?.toString() ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    productPrice(product),
                    style: const TextStyle(
                      color: royalBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductPage extends StatelessWidget {
  final dynamic product;

  const ProductPage({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final images = product['images'] as List<dynamic>? ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (images.isNotEmpty)
            Image.network(
              images[0]['src'],
              height: 300,
              fit: BoxFit.contain,
            ),
          const SizedBox(height: 20),
          Text(
            product['name']?.toString() ?? '',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            productPrice(product),
            style: const TextStyle(
              color: royalBlue,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'পণ্যের বিস্তারিত',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            (product['description'] ?? '')
                .toString()
                .replaceAll(RegExp(r'<[^>]*>'), ' ')
                .trim(),
          ),
        ],
      ),
    );
  }
}
