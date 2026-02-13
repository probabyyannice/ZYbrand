import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import '../models/product.dart';
import '../models/cart_item.dart';
import '../models/admin_user.dart';

class AppProvider with ChangeNotifier {
  List<Product> _products = [];
  List<CartItem> _cart = [];
  List<AdminUser> _adminUsers = [];
  AdminUser? _currentAdmin;

  List<Product> get products => _products;
  List<CartItem> get cart => _cart;
  AdminUser? get currentAdmin => _currentAdmin;
  bool get isAdminLoggedIn => _currentAdmin != null;

  int get cartCount => _cart.fold(0, (sum, item) => sum + item.quantity);

  double get cartTotal {
    double total = 0;
    for (var item in _cart) {
      final product = _products.firstWhere((p) => p.id == item.productId);
      total += product.finalPrice * item.quantity;
    }
    return total;
  }

  AppProvider() {
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _loadAdminUsers();
    await _loadProducts();
    await _loadCart();
  }

  // ===== ADMIN MANAGEMENT =====
  
  Future<void> _loadAdminUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? usersJson = prefs.getString('admin_users');
    
    if (usersJson != null) {
      final List<dynamic> decoded = json.decode(usersJson);
      _adminUsers = decoded.map((u) => AdminUser.fromJson(u)).toList();
    } else {
      // Default admin users
      _adminUsers = [
        AdminUser(
          id: '1',
          username: 'admin1',
          password: 'password1',
          displayName: 'Admin User 1',
        ),
        AdminUser(
          id: '2',
          username: 'admin2',
          password: 'password2',
          displayName: 'Admin User 2',
        ),
      ];
      await _saveAdminUsers();
    }
  }

  Future<void> _saveAdminUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = json.encode(_adminUsers.map((u) => u.toJson()).toList());
    await prefs.setString('admin_users', encoded);
  }

  Future<bool> adminLogin(String username, String password) async {
    try {
      final admin = _adminUsers.firstWhere(
        (u) => u.username == username && u.password == password,
      );
      _currentAdmin = admin;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  void adminLogout() {
    _currentAdmin = null;
    notifyListeners();
  }

  Future<bool> updateAdminCredentials({
    required String newUsername,
    required String newPassword,
    required String newDisplayName,
  }) async {
    if (_currentAdmin == null) return false;
    
    // Check if username is already taken by another admin
    final existing = _adminUsers.where(
      (u) => u.username == newUsername && u.id != _currentAdmin!.id
    );
    if (existing.isNotEmpty) return false;
    
    final index = _adminUsers.indexWhere((u) => u.id == _currentAdmin!.id);
    if (index != -1) {
      _adminUsers[index].username = newUsername;
      _adminUsers[index].password = newPassword;
      _adminUsers[index].displayName = newDisplayName;
      _currentAdmin = _adminUsers[index];
      await _saveAdminUsers();
      notifyListeners();
      return true;
    }
    return false;
  }

  // ===== PRODUCT MANAGEMENT =====
  
  Future<void> _loadProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final String? productsJson = prefs.getString('products');
    
    if (productsJson != null) {
      final List<dynamic> decoded = json.decode(productsJson);
      _products = decoded.map((p) => Product.fromJson(p)).toList();
    } else {
      _products = _getDefaultProducts();
      await _saveProducts();
    }
    notifyListeners();
  }

  Future<void> _saveProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = json.encode(_products.map((p) => p.toJson()).toList());
    await prefs.setString('products', encoded);
  }

  List<Product> _getDefaultProducts() {
    return [
      Product(
        id: '1',
        name: 'iPhone 15 Pro Max',
        category: 'Smartphones',
        price: 1199,
        discount: 15,
        stock: 25,
        featured: true,
        icon: '📱',
        description: 'Latest iPhone with A17 Pro chip, titanium design, and advanced camera system',
        specs: {
          'Display': '6.7-inch Super Retina XDR',
          'Processor': 'A17 Pro chip',
          'Camera': '48MP Main + 12MP Ultra Wide',
          'Battery': 'Up to 29 hours video playback',
          'Storage': '256GB / 512GB / 1TB',
        },
      ),
      Product(
        id: '2',
        name: 'Samsung Galaxy S24 Ultra',
        category: 'Smartphones',
        price: 1299,
        discount: 20,
        stock: 18,
        featured: true,
        icon: '📱',
        description: 'Premium Android flagship with S Pen, 200MP camera, and AI features',
        specs: {
          'Display': '6.8-inch Dynamic AMOLED 2X',
          'Processor': 'Snapdragon 8 Gen 3',
          'Camera': '200MP Wide + 50MP Periscope',
          'Battery': '5000mAh with 45W charging',
          'Storage': '256GB / 512GB / 1TB',
        },
      ),
      Product(
        id: '3',
        name: 'MacBook Pro 16" M3 Max',
        category: 'Computers',
        price: 3499,
        discount: 0,
        stock: 12,
        featured: true,
        icon: '💻',
        description: 'Ultimate performance laptop for professionals with M3 Max chip',
        specs: {
          'Display': '16.2-inch Liquid Retina XDR',
          'Processor': 'Apple M3 Max chip',
          'Memory': '36GB unified memory',
          'Storage': '1TB SSD',
          'Battery': 'Up to 22 hours',
        },
      ),
      Product(
        id: '4',
        name: 'Dell XPS 15',
        category: 'Computers',
        price: 1899,
        discount: 15,
        stock: 20,
        featured: true,
        icon: '💻',
        description: 'Premium Windows laptop with stunning InfinityEdge display',
        specs: {
          'Display': '15.6-inch OLED 3.5K',
          'Processor': 'Intel Core i9-13900H',
          'Memory': '32GB DDR5 RAM',
          'Storage': '1TB PCIe SSD',
          'Graphics': 'NVIDIA GeForce RTX 4070',
        },
      ),
    ];
  }

  Future<void> addProduct(Product product) async {
    _products.add(product);
    await _saveProducts();
    notifyListeners();
  }

  Future<void> updateProduct(String id, Product updatedProduct) async {
    final index = _products.indexWhere((p) => p.id == id);
    if (index != -1) {
      _products[index] = updatedProduct;
      await _saveProducts();
      notifyListeners();
    }
  }

  Future<void> deleteProduct(String id) async {
    _products.removeWhere((p) => p.id == id);
    await _saveProducts();
    notifyListeners();
  }

  Product? getProductById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  List<Product> getProductsByCategory(String category) {
    if (category.toLowerCase() == 'all') return _products;
    return _products.where((p) => p.category.toLowerCase() == category.toLowerCase()).toList();
  }

  List<Product> searchProducts(String query) {
    final lowerQuery = query.toLowerCase();
    return _products.where((p) =>
      p.name.toLowerCase().contains(lowerQuery) ||
      p.description.toLowerCase().contains(lowerQuery)
    ).toList();
  }

  // ===== CART MANAGEMENT =====
  
  Future<void> _loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final String? cartJson = prefs.getString('cart');
    
    if (cartJson != null) {
      final List<dynamic> decoded = json.decode(cartJson);
      _cart = decoded.map((c) => CartItem.fromJson(c)).toList();
    }
    notifyListeners();
  }

  Future<void> _saveCart() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = json.encode(_cart.map((c) => c.toJson()).toList());
    await prefs.setString('cart', encoded);
  }

  Future<void> addToCart(String productId) async {
    final product = getProductById(productId);
    if (product == null || product.stock <= 0) return;
    
    final existingIndex = _cart.indexWhere((item) => item.productId == productId);
    
    if (existingIndex != -1) {
      if (_cart[existingIndex].quantity < product.stock) {
        _cart[existingIndex].quantity++;
      }
    } else {
      _cart.add(CartItem(productId: productId, quantity: 1));
    }
    
    await _saveCart();
    notifyListeners();
  }

  Future<void> removeFromCart(String productId) async {
    _cart.removeWhere((item) => item.productId == productId);
    await _saveCart();
    notifyListeners();
  }

  Future<void> updateCartQuantity(String productId, int quantity) async {
    final product = getProductById(productId);
    if (product == null) return;
    
    if (quantity <= 0) {
      await removeFromCart(productId);
      return;
    }
    
    if (quantity > product.stock) return;
    
    final index = _cart.indexWhere((item) => item.productId == productId);
    if (index != -1) {
      _cart[index].quantity = quantity;
      await _saveCart();
      notifyListeners();
    }
  }

  Future<void> clearCart() async {
    _cart.clear();
    await _saveCart();
    notifyListeners();
  }
}
