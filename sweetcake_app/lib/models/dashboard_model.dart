/// Ringkasan dashboard admin.
class AdminDashboardModel {
  const AdminDashboardModel({
    required this.totalProducts,
    required this.totalCategories,
    required this.totalOrders,
    required this.totalRevenue,
    required this.pendingOrders,
    required this.completedOrders,
    required this.lowStockCount,
    required this.ordersByStatus,
    required this.salesChart,
    required this.lowStockProducts,
    required this.latestProducts,
    required this.recentOrders,
    required this.bestSellers,
  });

  final int totalProducts;
  final int totalCategories;
  final int totalOrders;
  final num totalRevenue;
  final int pendingOrders;
  final int completedOrders;
  final int lowStockCount;
  final List<StatusCount> ordersByStatus;
  final List<SalesPoint> salesChart;
  final List<LowStockProduct> lowStockProducts;
  final List<LatestProduct> latestProducts;
  final List<RecentOrder> recentOrders;
  final List<BestSeller> bestSellers;

  factory AdminDashboardModel.fromJson(Map<String, dynamic> json) {
    final stats = (json['stats'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<T> list<T>(String key, T Function(Map<String, dynamic>) build) =>
        ((json[key] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => build(e.cast<String, dynamic>()))
            .toList();

    return AdminDashboardModel(
      totalProducts: _int(stats['total_products']),
      totalCategories: _int(stats['total_categories']),
      totalOrders: _int(stats['total_orders']),
      totalRevenue: _num(stats['total_revenue']),
      pendingOrders: _int(stats['pending_orders']),
      completedOrders: _int(stats['completed_orders']),
      lowStockCount: _int(stats['low_stock_products']),
      ordersByStatus: list('orders_by_status', StatusCount.fromJson),
      salesChart: list('sales_chart', SalesPoint.fromJson),
      lowStockProducts: list('low_stock_products', LowStockProduct.fromJson),
      latestProducts: list('latest_products', LatestProduct.fromJson),
      recentOrders: list('recent_orders', RecentOrder.fromJson),
      bestSellers: list('best_sellers', BestSeller.fromJson),
    );
  }
}

/// Ringkasan dashboard pelanggan.
class UserDashboardModel {
  const UserDashboardModel({
    required this.totalOrders,
    required this.totalSpent,
    required this.pendingOrders,
    required this.availableProducts,
    required this.recentOrders,
    required this.recommendedProducts,
  });

  final int totalOrders;
  final num totalSpent;
  final int pendingOrders;
  final int availableProducts;
  final List<RecentOrder> recentOrders;
  final List<BestSeller> recommendedProducts;

  factory UserDashboardModel.fromJson(Map<String, dynamic> json) {
    final stats = (json['stats'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<T> list<T>(String key, T Function(Map<String, dynamic>) build) =>
        ((json[key] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => build(e.cast<String, dynamic>()))
            .toList();

    return UserDashboardModel(
      totalOrders: _int(stats['total_orders']),
      totalSpent: _num(stats['total_spent']),
      pendingOrders: _int(stats['pending_orders']),
      availableProducts: _int(stats['available_products']),
      recentOrders: list('recent_orders', RecentOrder.fromJson),
      recommendedProducts: list('recommended_products', BestSeller.fromJson),
    );
  }
}

class StatusCount {
  const StatusCount({required this.status, required this.total});
  final String status;
  final int total;
  factory StatusCount.fromJson(Map<String, dynamic> json) =>
      StatusCount(status: json['status'] as String? ?? '', total: _int(json['total']));
}

class SalesPoint {
  const SalesPoint({required this.date, required this.orders, required this.revenue});
  final DateTime? date;
  final int orders;
  final num revenue;
  factory SalesPoint.fromJson(Map<String, dynamic> json) => SalesPoint(
        date: json['date'] == null ? null : DateTime.tryParse('${json['date']}'),
        orders: _int(json['orders']),
        revenue: _num(json['revenue']),
      );
}

class LowStockProduct {
  const LowStockProduct({
    required this.id,
    required this.name,
    required this.stock,
    required this.price,
    this.imageUrl,
  });
  final int id;
  final String name;
  final int stock;
  final num price;
  final String? imageUrl;
  factory LowStockProduct.fromJson(Map<String, dynamic> json) => LowStockProduct(
        id: _int(json['id']),
        name: json['name'] as String? ?? '',
        stock: _int(json['stock']),
        price: _num(json['price']),
        imageUrl: json['image_url'] as String?,
      );
}

class LatestProduct {
  const LatestProduct({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.imageUrl,
    this.categoryName,
  });
  final int id;
  final String name;
  final num price;
  final int stock;
  final String? imageUrl;
  final String? categoryName;
  factory LatestProduct.fromJson(Map<String, dynamic> json) {
    final category = (json['category'] as Map?)?.cast<String, dynamic>();
    return LatestProduct(
      id: _int(json['id']),
      name: json['name'] as String? ?? '',
      price: _num(json['price']),
      stock: _int(json['stock']),
      imageUrl: json['image_url'] as String?,
      categoryName: category?['name'] as String?,
    );
  }
}

class RecentOrder {
  const RecentOrder({
    required this.id,
    required this.customerName,
    required this.totalPrice,
    required this.status,
    this.createdAt,
    this.itemCount,
  });
  final int id;
  final String? customerName;
  final num totalPrice;
  final String status;
  final DateTime? createdAt;
  final int? itemCount;
  factory RecentOrder.fromJson(Map<String, dynamic> json) => RecentOrder(
        id: _int(json['id']),
        customerName: json['customer_name'] as String?,
        totalPrice: _num(json['total_price']),
        status: json['status'] as String? ?? 'pending',
        createdAt:
            json['created_at'] == null ? null : DateTime.tryParse('${json['created_at']}'),
        itemCount: json['item_count'] == null ? null : _int(json['item_count']),
      );
}

class BestSeller {
  const BestSeller({
    required this.id,
    required this.name,
    required this.price,
    required this.sold,
    this.imageUrl,
  });
  final int id;
  final String name;
  final num price;
  final int sold;
  final String? imageUrl;
  factory BestSeller.fromJson(Map<String, dynamic> json) => BestSeller(
        id: _int(json['id']),
        name: json['name'] as String? ?? '',
        price: _num(json['price']),
        sold: _int(json['sold']),
        imageUrl: json['image_url'] as String?,
      );
}

int _int(Object? value) => int.tryParse('${value ?? 0}') ?? 0;
num _num(Object? value) => num.tryParse('${value ?? 0}') ?? 0;
