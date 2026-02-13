import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../services/app_provider.dart';
import '../models/product.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AppProvider>(context, listen: false);
      if (!provider.isAdminLoggedIn) {
        Navigator.pushReplacementNamed(context, '/admin-login');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () => Navigator.pushReplacementNamed(context, '/'),
          ),
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      endDrawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text('Admin Panel', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
                  Text(provider.currentAdmin?.displayName ?? '', style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            ListTile(leading: const Icon(Icons.dashboard), title: const Text('Dashboard'), selected: _selectedIndex == 0, onTap: () {Navigator.pop(context); setState(() => _selectedIndex = 0);}),
            ListTile(leading: const Icon(Icons.inventory), title: const Text('Products'), selected: _selectedIndex == 1, onTap: () {Navigator.pop(context); setState(() => _selectedIndex = 1);}),
            ListTile(leading: const Icon(Icons.person), title: const Text('Profile'), selected: _selectedIndex == 2, onTap: () {Navigator.pop(context); setState(() => _selectedIndex = 2);}),
            const Divider(),
            ListTile(leading: const Icon(Icons.logout), title: const Text('Logout'), onTap: () {
              provider.adminLogout();
              Navigator.pushReplacementNamed(context, '/');
            }),
          ],
        ),
      ),
      body: IndexedStack(index: _selectedIndex, children: const [_DashboardTab(), _ProductsTab(), _ProfileTab()]),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    final totalProducts = provider.products.length;
    final lowStock = provider.products.where((p) => p.stock < 10).length;
    final totalValue = provider.products.fold(0.0, (sum, p) => sum + (p.price * p.stock));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Overview', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
          const SizedBox(height: 24),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: MediaQuery.of(context).size.width > 900 ? 3 : (MediaQuery.of(context).size.width > 600 ? 2 : 1),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 2,
            children: [
              _statCard('Total Products', '$totalProducts', Icons.inventory_2, Colors.blue),
              _statCard('Low Stock', '$lowStock', Icons.warning, Colors.orange),
              _statCard('Inventory Value', '\$${totalValue.toStringAsFixed(0)}', Icons.attach_money, Colors.green),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color)),
            Text(title, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

class _ProductsTab extends StatelessWidget {
  const _ProductsTab();

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Text('Products Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showProductDialog(context, null),
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: provider.products.length,
            itemBuilder: (context, index) {
              final product = provider.products[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.deepOrange.withOpacity(0.7), Colors.orange.withOpacity(0.7)]),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(child: Text(product.icon, style: const TextStyle(fontSize: 24))),
                  ),
                  title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${product.category} • \$${product.price} • Stock: ${product.stock}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _showProductDialog(context, product)),
                      IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteProduct(context, product.id)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showProductDialog(BuildContext context, Product? product) {
    final isEdit = product != null;
    final nameController = TextEditingController(text: product?.name ?? '');
    final priceController = TextEditingController(text: product?.price.toString() ?? '');
    final stockController = TextEditingController(text: product?.stock.toString() ?? '');
    final descController = TextEditingController(text: product?.description ?? '');
    final discountController = TextEditingController(text: product?.discount.toString() ?? '0');
    String category = product?.category ?? 'Smartphones';
    String icon = product?.icon ?? '📱';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit Product' : 'Add Product'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: ['Smartphones', 'Computers'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => category = v!,
              ),
              const SizedBox(height: 12),
              TextField(controller: priceController, decoration: const InputDecoration(labelText: 'Price'), keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(controller: stockController, decoration: const InputDecoration(labelText: 'Stock'), keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(controller: discountController, decoration: const InputDecoration(labelText: 'Discount %'), keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: icon,
                decoration: const InputDecoration(labelText: 'Icon'),
                items: ['📱', '💻', '⌚', '🎧', '📷', '🖥️'].map((i) => DropdownMenuItem(value: i, child: Text(i, style: const TextStyle(fontSize: 24)))).toList(),
                onChanged: (v) => icon = v!,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final provider = Provider.of<AppProvider>(context, listen: false);
              final newProduct = Product(
                id: isEdit ? product.id : const Uuid().v4(),
                name: nameController.text,
                category: category,
                price: double.parse(priceController.text),
                stock: int.parse(stockController.text),
                discount: int.parse(discountController.text),
                description: descController.text,
                icon: icon,
                specs: isEdit ? product.specs : {'Display': 'TBD', 'Processor': 'TBD'},
              );
              
              if (isEdit) {
                provider.updateProduct(product.id, newProduct);
              } else {
                provider.addProduct(newProduct);
              }
              
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? 'Product updated' : 'Product added')));
            },
            child: Text(isEdit ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }

  void _deleteProduct(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Provider.of<AppProvider>(context, listen: false).deleteProduct(id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product deleted')));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    final admin = provider.currentAdmin!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Profile Settings', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
          const SizedBox(height: 32),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  ListTile(title: const Text('Username'), subtitle: Text(admin.username)),
                  ListTile(title: const Text('Display Name'), subtitle: Text(admin.displayName)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _showChangeCredentialsDialog(context),
                    child: const Text('Change Credentials'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showChangeCredentialsDialog(BuildContext context) {
    final provider = Provider.of<AppProvider>(context, listen: false);
    final usernameController = TextEditingController(text: provider.currentAdmin!.username);
    final passwordController = TextEditingController();
    final displayNameController = TextEditingController(text: provider.currentAdmin!.displayName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Credentials'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: usernameController, decoration: const InputDecoration(labelText: 'Username')),
            const SizedBox(height: 12),
            TextField(controller: passwordController, decoration: const InputDecoration(labelText: 'New Password'), obscureText: true),
            const SizedBox(height: 12),
            TextField(controller: displayNameController, decoration: const InputDecoration(labelText: 'Display Name')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final success = await provider.updateAdminCredentials(
                newUsername: usernameController.text,
                newPassword: passwordController.text.isEmpty ? provider.currentAdmin!.password : passwordController.text,
                newDisplayName: displayNameController.text,
              );
              
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(success ? 'Credentials updated' : 'Username already taken')),
                );
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }
}
