import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'บันทึกราคา',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: Colors.black,
      ),
      home: const HomePage(),
    );
  }
}

// ---------- ข้อมูล ----------

const String caseCategory = 'เคส';
const String filmCategory = 'ฟิล์ม';
const String accessoryCategory = 'อุปกรณ์'; // ใหม่: อุปกรณ์มือถือ

IconData categoryIcon(String category) {
  switch (category) {
    case caseCategory:
      return Icons.phone_android;
    case filmCategory:
      return Icons.layers;
    default:
      return Icons.headphones; // อุปกรณ์มือถือ
  }
}

// สินค้า 1 รายการ: ประเภท + ชื่อรุ่น + ราคา พร้อมเวลาที่ขายแต่ละครั้ง
class Product {
  final String category;
  final String model;
  final double price;
  final List<DateTime> soldAt = [];

  Product(this.category, this.model, this.price);

  int get quantity => soldAt.length;
  int get todayQuantity => soldAt.where(isToday).length;
}

bool isToday(DateTime d) {
  final now = DateTime.now();
  return d.year == now.year && d.month == now.month && d.day == now.day;
}

// แสดงราคาแบบมีคอมมา เช่น 12,500
String formatPrice(double value) {
  final text = value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
  final parts = text.split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (m) => ',',
  );
  return parts.length > 1 ? '$whole.${parts[1]}' : whole;
}

// ---------- หน้าแรก: แท็บเลือก เคส / ฟิล์ม / อุปกรณ์ ----------

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // ข้อมูลทั้งหมด ใช้ร่วมกันทุกแท็บ
  final List<Product> products = [];

  void openSummary() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SummaryPage(products: products)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('บันทึกราคา'),
          backgroundColor: Colors.black,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.phone_android), text: caseCategory),
              Tab(icon: Icon(Icons.layers), text: filmCategory),
              Tab(icon: Icon(Icons.headphones), text: accessoryCategory),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            CategoryPage(
              category: caseCategory,
              products: products,
              onOpenSummary: openSummary,
            ),
            CategoryPage(
              category: filmCategory,
              products: products,
              onOpenSummary: openSummary,
            ),
            CategoryPage(
              category: accessoryCategory,
              products: products,
              onOpenSummary: openSummary,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- หน้ากรอกข้อมูลของแต่ละประเภท ----------

class CategoryPage extends StatefulWidget {
  final String category;
  final List<Product> products;
  final VoidCallback onOpenSummary;

  const CategoryPage({
    super.key,
    required this.category,
    required this.products,
    required this.onOpenSummary,
  });

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage>
    with AutomaticKeepAliveClientMixin {
  final modelController = TextEditingController();
  final priceController = TextEditingController();
  final searchController = TextEditingController();
  String searchText = '';

  // จำค่าที่พิมพ์ไว้ตอนสลับแท็บ
  @override
  bool get wantKeepAlive => true;

  void showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // เพิ่มรายการ ถ้าประเภท ชื่อรุ่น และราคาซ้ำ จะนับเพิ่มแทน
  void addProduct() {
    final model = modelController.text.trim();
    final price = double.tryParse(priceController.text.trim());

    if (model.isEmpty || price == null) {
      showMessage('กรุณากรอกชื่อรุ่นและราคาให้ถูกต้อง');
      return;
    }

    setState(() {
      final existing = widget.products.where((p) =>
      p.category == widget.category &&
          p.model.toLowerCase() == model.toLowerCase() &&
          p.price == price);

      if (existing.isNotEmpty) {
        existing.first.soldAt.add(DateTime.now());
      } else {
        widget.products.add(
          Product(widget.category, model, price)..soldAt.add(DateTime.now()),
        );
      }
    });

    modelController.clear();
    priceController.clear();
    FocusScope.of(context).unfocus();
  }

  // ลดจำนวนทีละ 1 ถ้าเหลือ 0 จะลบรายการออก
  void removeOne(Product p) {
    setState(() {
      p.soldAt.removeLast();
      if (p.quantity == 0) widget.products.remove(p);
    });
  }

  @override
  void dispose() {
    modelController.dispose();
    priceController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    // เฉพาะประเภทนี้ + ตรงกับคำค้นหา
    final filtered = widget.products
        .where((p) => p.category == widget.category)
        .where((p) => searchText.isEmpty ||
        p.model.toLowerCase().contains(searchText.toLowerCase()))
        .toList();

    final hasAny =
    widget.products.any((p) => p.category == widget.category);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ช่องกรอกชื่อรุ่น
          TextField(
            controller: modelController,
            decoration: InputDecoration(
              labelText: 'ชื่อรุ่น${widget.category}',
              prefixIcon: Icon(categoryIcon(widget.category)),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          // ช่องกรอกราคา
          TextField(
            controller: priceController,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'ราคา (บาท)',
              prefixIcon: Icon(Icons.payments_outlined),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => addProduct(),
          ),
          const SizedBox(height: 12),

          // ปุ่มบันทึก + ปุ่มไปหน้ายอดขาย
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: addProduct,
                    icon: const Icon(Icons.add),
                    label: Text('บันทึก${widget.category}'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: widget.onOpenSummary,
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('ยอดขายวันนี้'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ช่องค้นหา
          TextField(
            controller: searchController,
            onChanged: (value) => setState(() => searchText = value.trim()),
            decoration: InputDecoration(
              hintText: 'ค้นหาชื่อรุ่น${widget.category}',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              isDense: true,
              suffixIcon: searchText.isEmpty
                  ? null
                  : IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  searchController.clear();
                  setState(() => searchText = '');
                },
              ),
            ),
          ),
          const SizedBox(height: 8),

          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'รายการ${widget.category} (${filtered.length})',
              style:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(),

          // รายการ
          Expanded(
            child: filtered.isEmpty
                ? Center(
              child: Text(hasAny
                  ? 'ไม่พบรุ่นที่ค้นหา'
                  : 'ยังไม่มีรายการ${widget.category}'),
            )
                : ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final p = filtered[index];
                final name = p.quantity > 1
                    ? '${p.model} x${p.quantity}'
                    : p.model;
                final subtitle = p.quantity > 1
                    ? '${formatPrice(p.price)} บาท  •  รวม ${formatPrice(p.price * p.quantity)} บาท'
                    : '${formatPrice(p.price)} บาท';

                return Card(
                  child: ListTile(
                    leading: Icon(categoryIcon(p.category)),
                    title: Text(name),
                    subtitle: Text(subtitle),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      tooltip: 'ลด 1',
                      onPressed: () => removeOne(p),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- หน้าสรุปยอดขายวันนี้ ----------

class SummaryPage extends StatelessWidget {
  final List<Product> products;

  const SummaryPage({super.key, required this.products});

  double totalOf(Iterable<Product> items) =>
      items.fold<double>(0, (sum, p) => sum + p.price * p.todayQuantity);

  int countOf(Iterable<Product> items) =>
      items.fold<int>(0, (sum, p) => sum + p.todayQuantity);

  @override
  Widget build(BuildContext context) {
    final todayItems = products.where((p) => p.todayQuantity > 0).toList()
      ..sort((a, b) => a.category.compareTo(b.category));
    final caseItems = todayItems.where((p) => p.category == caseCategory);
    final filmItems = todayItems.where((p) => p.category == filmCategory);
    final accessoryItems =
    todayItems.where((p) => p.category == accessoryCategory);

    final now = DateTime.now();
    final dateText = '${now.day}/${now.month}/${now.year + 543}';
    final colors = Theme.of(context).colorScheme;

    Widget categoryCard(String category, Iterable<Product> items) {
      return Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(
              children: [
                Icon(categoryIcon(category)),
                const SizedBox(height: 4),
                Text(category, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${formatPrice(totalOf(items))} บาท',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Text('${countOf(items)} ชิ้น'),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('ยอดขายวันนี้'),
        backgroundColor: colors.primaryContainer,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ยอดรวมทั้งหมด
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
                      Text('วันที่ $dateText',
                          style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 8),
                      Text(
                        '${formatPrice(totalOf(todayItems))} บาท',
                        style: const TextStyle(
                            fontSize: 36, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text('ขายได้ทั้งหมด ${countOf(todayItems)} ชิ้น',
                          style: const TextStyle(fontSize: 16)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // แยกยอด เคส / ฟิล์ม / อุปกรณ์
            Row(
              children: [
                categoryCard(caseCategory, caseItems),
                const SizedBox(width: 8),
                categoryCard(filmCategory, filmItems),
                const SizedBox(width: 8),
                categoryCard(accessoryCategory, accessoryItems),
              ],
            ),
            const SizedBox(height: 16),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text('รายละเอียด',
                  style:
                  TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const Divider(),

            // รายละเอียดแต่ละรุ่น
            Expanded(
              child: todayItems.isEmpty
                  ? const Center(child: Text('วันนี้ยังไม่มียอดขาย'))
                  : ListView.builder(
                itemCount: todayItems.length,
                itemBuilder: (context, index) {
                  final p = todayItems[index];
                  return ListTile(
                    leading: Icon(categoryIcon(p.category)),
                    title: Text('${p.category} ${p.model}'),
                    subtitle: Text(
                        '${formatPrice(p.price)} บาท x ${p.todayQuantity}'),
                    trailing: Text(
                      '${formatPrice(p.price * p.todayQuantity)} บาท',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}