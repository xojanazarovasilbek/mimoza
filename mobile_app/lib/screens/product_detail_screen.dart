import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/store_api.dart';
import '../state/account_controller.dart';
import '../state/cart_model.dart';
import '../widgets/product_image.dart';
import '../widgets/product_card.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    required this.api,
    required this.cart,
    required this.product,
    required this.account,
    required this.onOpenProfile,
    super.key,
  });

  final StoreApi api;
  final CartModel cart;
  final Product product;
  final AccountController account;
  final VoidCallback onOpenProfile;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<Product> _product;
  int _imageIndex = 0;
  final _commentController = TextEditingController();
  final List<ProductComment> _newComments = [];
  bool _sendingComment = false;
  String? _commentError;

  @override
  void initState() {
    super.initState();
    _product = widget.api.fetchProduct(widget.product.slug);
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitComment(int productId) async {
    final token = widget.account.accessToken;
    final text = _commentController.text.trim();
    if (token == null) {
      setState(() => _commentError = 'Izoh yozish uchun hisobingizga kiring.');
      return;
    }
    if (text.isEmpty) {
      setState(() => _commentError = 'Izoh matnini kiriting.');
      return;
    }
    setState(() {
      _sendingComment = true;
      _commentError = null;
    });
    try {
      final comment = await widget.api.addProductComment(
        productId,
        text,
        token,
      );
      if (mounted) {
        setState(() {
          _newComments.insert(0, comment);
          _commentController.clear();
        });
      }
    } on StoreApiException catch (error) {
      if (mounted) setState(() => _commentError = error.message);
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
  }

  Widget _comments(Product product) {
    final comments = product.comments;
    if (comments == null) {
      return const Text('Izohlarni ko‘rish uchun serverni yangilash kerak.');
    }
    final allComments = [..._newComments, ...comments];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Izohlar',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: widget.account,
          builder: (context, _) {
            if (widget.account.accessToken == null) {
              return TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onOpenProfile();
                },
                child: const Text('Izoh yozish uchun hisobingizga kiring'),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const ValueKey('product-comment-input'),
                  controller: _commentController,
                  enabled: !_sendingComment,
                  maxLength: 1000,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Izohingiz'),
                ),
                FilledButton(
                  onPressed: _sendingComment
                      ? null
                      : () => _submitComment(product.id),
                  child: Text(
                    _sendingComment ? 'Yuborilmoqda...' : 'Izoh qoldirish',
                  ),
                ),
              ],
            );
          },
        ),
        if (_commentError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _commentError!,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        const SizedBox(height: 16),
        if (allComments.isEmpty)
          const Text('Bu mahsulotga hali izoh qoldirilmagan.')
        else
          for (final comment in allComments)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    comment.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${comment.createdAt.toLocal().day.toString().padLeft(2, '0')}.'
                    '${comment.createdAt.toLocal().month.toString().padLeft(2, '0')}.'
                    '${comment.createdAt.toLocal().year}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(comment.text),
                ],
              ),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mahsulot')),
      body: FutureBuilder<Product>(
        future: _product,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: mimozaGold),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: mimozaCream),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(
                        () => _product = widget.api.fetchProduct(
                          widget.product.slug,
                        ),
                      ),
                      child: const Text('Qayta urinish'),
                    ),
                  ],
                ),
              ),
            );
          }

          final product = snapshot.data!;
          final images = [
            if (product.imageUrl.isNotEmpty) product.imageUrl,
            ...product.imageUrls.where((url) => url != product.imageUrl),
          ];
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: images.length <= 1
                          ? ProductImage(
                              url: images.isEmpty ? '' : images.first,
                            )
                          : PageView.builder(
                              itemCount: images.length,
                              onPageChanged: (index) =>
                                  setState(() => _imageIndex = index),
                              itemBuilder: (context, index) =>
                                  ProductImage(url: images[index]),
                            ),
                    ),
                    if (images.length > 1)
                      Center(
                        child: Text(
                          '${_imageIndex + 1} / ${images.length}',
                          style: const TextStyle(color: mimozaCream),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Text(
                        product.category.name.toUpperCase(),
                        style: const TextStyle(
                          color: mimozaGold,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Text(
                        product.name,
                        style: const TextStyle(
                          color: mimozaCream,
                          fontSize: 27,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                      child: Text(
                        formatUzs(product.price),
                        style: const TextStyle(
                          color: mimozaGold,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (product.description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Text(
                          product.description,
                          style: const TextStyle(
                            color: Color(0xFFE0D1C9),
                            height: 1.5,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: Text(
                        'Omborda: ${product.stockQuantity} ta',
                        style: const TextStyle(
                          color: Color(0xFFD7C7BF),
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                      child: _comments(product),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: product.stockQuantity > 0
                          ? () {
                              widget.cart.add(product);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Savatga qo‘shildi'),
                                ),
                              );
                            }
                          : null,
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: const Text('Savatga qo‘shish'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
