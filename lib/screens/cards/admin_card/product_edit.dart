import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class EditProductScreen extends StatefulWidget {
  final DocumentSnapshot productDoc; // ទទួលយក Document របស់ទំនិញដែលត្រូវកែប្រែ

  const EditProductScreen({super.key, required this.productDoc});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _discountController;
  late final TextEditingController _textController;

  bool _isLoading = false;
  String? _selectedModel;
  late String _selectedImagePath;

  // បញ្ជីរូបភាពក្នុង Assets របស់អ្នក (ដូចគ្នានឹង Add Screen)
  final List<String> _localImages = const [
    'assets/images/iPhone-17-p.jpg',
    'assets/images/i-14-p.png',
    'assets/images/i-14-pu.png',
    'assets/images/i-16e-h.png',
    'assets/images/i-16p-h.png',
    'assets/images/i-17-b.png',
    'assets/images/i-17-o.png',
    'assets/images/i-17a-s.png',
    'assets/images/o-a5-w.png',
    'assets/images/o-f-n6.png',
    'assets/images/o-r15-b.png',
    'assets/images/v-1-pu.png',
    'assets/images/v-2-g.png',
    'assets/images/v-3-b.png',
    'assets/images/v-4-b.png',
    'assets/images/v-5-p.png',
    'assets/images/v-6-p.png',
    'assets/images/v-7-w.png',
    'assets/images/x-1-w.png',
    'assets/images/x-2-g.png',
    'assets/images/x-3-w.png',
    'assets/images/x-4-p.png',
    'assets/images/x-5-w.png',
    'assets/images/x-6-b.png',
    'assets/images/x-7-p.png',
    'assets/images/x-8-w.png',
    'assets/images/h-1-b.png',
    'assets/images/h-2-g.png',
    'assets/images/h-3-b.png',
    'assets/images/h-4-bu.png',
    'assets/images/h-5.png',
  ];

  @override
  void initState() {
    super.initState();
    // ទាញយកទិន្នន័យចាស់ពី Document មកใส่ Controllers
    final data = widget.productDoc.data() as Map<String, dynamic>;

    _nameController = TextEditingController(text: data['name'] ?? '');
    _priceController = TextEditingController(
      text: data['price'] != null ? data['price'].toString() : '',
    );
    _discountController = TextEditingController(
      text: data['discount'] != null ? data['discount'].toString() : '',
    );
    _textController = TextEditingController(text: data['text'] ?? '');

    _selectedModel = data['model'];

    // ពិនិត្យមើល Path រូបភាពថាតើមានក្នុង List ឬអត់
    String img = data['image'] ?? _localImages.first;
    if (_localImages.contains(img)) {
      _selectedImagePath = img;
    } else {
      _selectedImagePath = _localImages.first;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _discountController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _updateProduct() async {
    if (_nameController.text.trim().isEmpty || 
        _priceController.text.trim().isEmpty || 
        _selectedModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields and select a model")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // ធ្វើបច្ចុប្បន្នភាពទិន្នន័យក្នុង Firestore (Update)
      await FirebaseFirestore.instance
          .collection('products')
          .doc(widget.productDoc.id)
          .update({
        'name': _nameController.text.trim(),
        'model': _selectedModel,
        'price': double.tryParse(_priceController.text.trim()) ?? 0.0,
        'discount': double.tryParse(_discountController.text.trim()) ?? 0.0,
        'image': _selectedImagePath,
        'text': _textController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Product Updated Successfully!")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            title: Text(
              "Edit Product",
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            iconTheme: IconThemeData(color: textColor),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // 1. Image Preview & Dropdown
                  Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        _selectedImagePath,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 50),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 2. Select Image from Assets Dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedImagePath,
                    dropdownColor: cardColor,
                    style: TextStyle(color: textColor, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: "Select Image from Assets",
                      labelStyle: TextStyle(color: subtitleColor),
                      filled: true,
                      fillColor: cardColor,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                      ),
                    ),
                    items: _localImages.map((String path) {
                      return DropdownMenuItem<String>(
                        value: path,
                        child: Text(
                          path.replaceAll('assets/images/', ''),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: textColor),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedImagePath = val);
                    },
                  ),
                  const SizedBox(height: 16),

                  // 3. Select Model from Firestore StreamBuilder
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('models').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const LinearProgressIndicator();
                      }

                      final List<String> modelList = snapshot.data!.docs
                          .map((d) => (d.data() as Map<String, dynamic>)['name'].toString())
                          .toList();

                      // ប្រសិនបើ Model ដើមមិនមានក្នុងបញ្ជី យកតម្លៃដំបូងជំនួសសិន
                      if (_selectedModel == null || !modelList.contains(_selectedModel)) {
                        if (modelList.isNotEmpty) {
                          _selectedModel = modelList.first;
                        }
                      }

                      return DropdownButtonFormField<String>(
                        value: _selectedModel,
                        dropdownColor: cardColor,
                        style: TextStyle(color: textColor, fontSize: 14),
                        decoration: InputDecoration(
                          labelText: "Select Model from Database",
                          labelStyle: TextStyle(color: subtitleColor),
                          filled: true,
                          fillColor: cardColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                          ),
                        ),
                        items: modelList.map((String modelName) {
                          return DropdownMenuItem<String>(
                            value: modelName,
                            child: Text(modelName, style: TextStyle(color: textColor)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() => _selectedModel = val);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // 4. Product Name TextField
                  TextField(
                    controller: _nameController,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      labelText: "Product Name",
                      labelStyle: TextStyle(color: subtitleColor),
                      filled: true,
                      fillColor: cardColor,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. Price TextField
                  TextField(
                    controller: _priceController,
                    style: TextStyle(color: textColor),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: "Price (\$)",
                      labelStyle: TextStyle(color: subtitleColor),
                      filled: true,
                      fillColor: cardColor,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 6. Discount TextField
                  TextField(
                    controller: _discountController,
                    style: TextStyle(color: textColor),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Discount (%)",
                      labelStyle: TextStyle(color: subtitleColor),
                      filled: true,
                      fillColor: cardColor,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 7. Description / Text TextField
                  TextField(
                    controller: _textController,
                    style: TextStyle(color: textColor),
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: "Description / Text",
                      labelStyle: TextStyle(color: subtitleColor),
                      filled: true,
                      fillColor: cardColor,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // 8. Update Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.bgColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _isLoading ? null : _updateProduct,
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Update Product",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}