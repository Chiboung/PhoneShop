import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/services/cart_manager.dart';
import 'package:project_t1/screens/buy_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : AppColors.white;
        
        final textColor = isDarkMode ? AppColors.darkText : AppColors.black;
        final subtitleColor = isDarkMode ? Colors.grey[400]! : Colors.grey[600]!;
        final iconColor = isDarkMode ? Colors.grey[600]! : Colors.grey[400]!;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            title: Text('My Cart', style: TextStyle(color: textColor)),
            backgroundColor: backgroundColor,
            foregroundColor: textColor,
            elevation: 0,
          ),
          body: ValueListenableBuilder<List<Map<String, dynamic>>>(
            valueListenable: cartManager.cartNotifier,
            builder: (context, cartItems, child) {
              if (cartItems.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 80, color: iconColor),
                      const SizedBox(height: 12),
                      Text(
                        'Your cart is empty',
                        style: TextStyle(fontSize: 16, color: subtitleColor),
                      ),
                    ],
                  ),
                );
              }

              double totalPrice = 0;
              for (var item in cartItems) {
                final double price = (item['price'] ?? 0).toDouble();
                final double discount = (item['discount'] ?? 0).toDouble();
                final double finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;
                final int qty = item['quantity'] ?? 1;
                totalPrice += finalPrice * qty;
              }

              return Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: cartItems.length,
                      itemBuilder: (context, index) {
                        final item = cartItems[index];
                        final String title = item['name'] ?? 'Product';
                        final double price = (item['price'] ?? 0).toDouble();
                        final double discount = (item['discount'] ?? 0).toDouble();
                        final double finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;
                        final String imageUrl = item['image'] ?? item['imageUrl'] ?? '';
                        final int qty = item['quantity'] ?? 1;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.05),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: 70,
                                  constraints: const BoxConstraints(
                                    minHeight: 70,
                                    maxHeight: 120,
                                  ),
                                  color: isDarkMode ? AppColors.darkCard : AppColors.white,
                                  child: imageUrl.isNotEmpty
                                      ? (imageUrl.startsWith('http')
                                          ? Image.network(
                                              imageUrl,
                                              fit: BoxFit.cover,
                                            )
                                          : Image.asset(
                                              imageUrl,
                                              fit: BoxFit.cover,
                                            ))
                                      : const Center(
                                          child: Icon(Icons.image, color: Colors.grey),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '\$${finalPrice.toStringAsFixed(2)} x $qty',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.lightBlue,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.red),
                                onPressed: () {
                                  cartManager.removeFromCart(index);
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.black.withOpacity(isDarkMode ? 0.3 : 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total:', style: TextStyle(fontSize: 12, color: subtitleColor)),
                            Text(
                              '\$${totalPrice.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton(
                          onPressed: () {
                            // FIX: Pass cartItems properly to BuyScreen for cart checkout flow
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => BuyScreen(cartItems: cartItems),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.bgColor,
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Checkout',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}