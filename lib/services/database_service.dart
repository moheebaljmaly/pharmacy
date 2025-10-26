import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/medicine.dart';
import '../models/customer.dart';
import '../models/supplier.dart';
import '../models/sale.dart';
import '../models/purchase.dart';
import '../models/sale_history.dart'; // Import sale history model
import '../models/closed_year.dart';
import '../models/payment.dart'; // Import payment model

class DatabaseService extends ChangeNotifier {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'pharmacy.db');

    return await openDatabase(
      path,
      version: 8,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create medicines table
    await db.execute('''
      CREATE TABLE medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        barcode TEXT UNIQUE NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL,
        expiryDate TEXT NOT NULL,
        supplier TEXT NOT NULL,
        cost REAL NOT NULL,
        category TEXT,
        drugType TEXT
      )
    ''');

    // Create customers table
    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        notes TEXT,
        creditLimit REAL NOT NULL,
        currentDebt REAL NOT NULL
      )
    ''');

    // Create suppliers table
    await db.execute('''
      CREATE TABLE suppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT,
        address TEXT,
        totalDebt REAL NOT NULL
      )
    ''');

    // Create sales table
    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        discount REAL NOT NULL,
        tax REAL NOT NULL,
        netAmount REAL NOT NULL,
        paymentType TEXT NOT NULL,
        customerId INTEGER,
        patientName TEXT,
        FOREIGN KEY (customerId) REFERENCES customers (id)
      )
    ''');

    // Create sale_items table
    await db.execute('''
      CREATE TABLE sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        saleId INTEGER NOT NULL,
        medicineId INTEGER NOT NULL,
        medicineName TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unitPrice REAL NOT NULL,
        totalPrice REAL NOT NULL,
        profit REAL NOT NULL DEFAULT 0.0,
        FOREIGN KEY (saleId) REFERENCES sales (id)
      )
    ''');

    // Create sale_history table for customer invoices
    await db.execute('''
      CREATE TABLE sale_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customerId INTEGER NOT NULL,
        saleId INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        FOREIGN KEY (customerId) REFERENCES customers (id),
        FOREIGN KEY (saleId) REFERENCES sales (id)
      )
    ''');

    // Create payments table for payment records
    await db.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customerId INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (customerId) REFERENCES customers (id)
      )
    ''');

    // Create purchases table
    await db.execute('''
      CREATE TABLE purchases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        supplierId INTEGER NOT NULL,
        supplierName TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        discount REAL NOT NULL,
        tax REAL NOT NULL,
        netAmount REAL NOT NULL,
        paidAmount REAL NOT NULL,
        remainingAmount REAL NOT NULL,
        FOREIGN KEY (supplierId) REFERENCES suppliers (id)
      )
    ''');

    // Create purchase_items table
    await db.execute('''
      CREATE TABLE purchase_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchaseId INTEGER NOT NULL,
        medicineId INTEGER NOT NULL,
        medicineName TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        cost REAL NOT NULL,
        totalPrice REAL NOT NULL,
        FOREIGN KEY (purchaseId) REFERENCES purchases (id)
      )
    ''');

    // Create closed_years table
    await db.execute('''
      CREATE TABLE closed_years (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year INTEGER NOT NULL UNIQUE,
        closedAt TEXT NOT NULL,
        totalSales REAL NOT NULL,
        totalProfit REAL NOT NULL,
        totalRevenue REAL NOT NULL,
        totalTransactions INTEGER NOT NULL,
        notes TEXT
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 7) {
      // Add drugType column to medicines table
      await db.execute('ALTER TABLE medicines ADD COLUMN drugType TEXT');
    }
    if (oldVersion < 8) {
      // Create closed_years table
      await db.execute('''
        CREATE TABLE closed_years (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          year INTEGER NOT NULL UNIQUE,
          closedAt TEXT NOT NULL,
          totalSales REAL NOT NULL,
          totalProfit REAL NOT NULL,
          totalRevenue REAL NOT NULL,
          totalTransactions INTEGER NOT NULL,
          notes TEXT
        )
      ''');
    }
    if (oldVersion < 2) {
      // Ensure sale_history table exists for credit sales tracking
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sale_history (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          customerId INTEGER NOT NULL,
          saleId INTEGER NOT NULL,
          amount REAL NOT NULL,
          date TEXT NOT NULL,
          FOREIGN KEY (customerId) REFERENCES customers (id),
          FOREIGN KEY (saleId) REFERENCES sales (id)
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE medicines ADD COLUMN category TEXT');
    }
    if (oldVersion < 4) {
      // Add patientName column to sales table
      await db.execute('ALTER TABLE sales ADD COLUMN patientName TEXT');
    }
    if (oldVersion < 5) {
      // Create payments table for payment records
      await db.execute('''
        CREATE TABLE IF NOT EXISTS payments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          customerId INTEGER NOT NULL,
          amount REAL NOT NULL,
          date TEXT NOT NULL,
          notes TEXT,
          FOREIGN KEY (customerId) REFERENCES customers (id)
        )
      ''');
    }
    if (oldVersion < 6) {
      // Add profit column to sale_items table
      await db.execute('ALTER TABLE sale_items ADD COLUMN profit REAL NOT NULL DEFAULT 0.0');
    }
  }

  // Medicine operations
  Future<int> insertMedicine(Medicine medicine) async {
    final db = await database;
    final result = await db.insert('medicines', medicine.toMap());
    notifyListeners();
    return result;
  }

  Future<List<Medicine>> getAllMedicines() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('medicines');
    return List.generate(maps.length, (i) {
      return Medicine.fromMap(maps[i]);
    });
  }

  Future<Medicine?> getMedicine(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'medicines',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Medicine.fromMap(maps.first);
    }
    return null;
  }

  Future<Medicine?> getMedicineByBarcode(String barcode) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'medicines',
      where: 'barcode = ?',
      whereArgs: [barcode],
    );
    if (maps.isNotEmpty) {
      return Medicine.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateMedicine(Medicine medicine) async {
    final db = await database;
    final result = await db.update(
      'medicines',
      medicine.toMap(),
      where: 'id = ?',
      whereArgs: [medicine.id],
    );
    notifyListeners();
    return result;
  }

  Future<int> deleteMedicine(int id) async {
    final db = await database;
    final result = await db.delete(
      'medicines',
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
    return result;
  }

  // Customer operations
  Future<int> insertCustomer(Customer customer) async {
    final db = await database;
    final result = await db.insert('customers', customer.toMap());
    notifyListeners();
    return result;
  }

  Future<List<Customer>> getAllCustomers() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('customers');
    return List.generate(maps.length, (i) {
      return Customer.fromMap(maps[i]);
    });
  }

  Future<Customer?> getCustomerById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Customer.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateCustomer(Customer customer) async {
    final db = await database;
    final result = await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
    notifyListeners();
    return result;
  }

  Future<int> deleteCustomer(int id) async {
    final db = await database;
    final result = await db.delete(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
    return result;
  }

  // Supplier operations
  Future<int> insertSupplier(Supplier supplier) async {
    final db = await database;
    final result = await db.insert('suppliers', supplier.toMap());
    notifyListeners();
    return result;
  }

  Future<List<Supplier>> getAllSuppliers() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('suppliers');
    return List.generate(maps.length, (i) {
      return Supplier.fromMap(maps[i]);
    });
  }

  Future<int> updateSupplier(Supplier supplier) async {
    final db = await database;
    final result = await db.update(
      'suppliers',
      supplier.toMap(),
      where: 'id = ?',
      whereArgs: [supplier.id],
    );
    notifyListeners();
    return result;
  }

  Future<int> deleteSupplier(int id) async {
    final db = await database;
    final result = await db.delete(
      'suppliers',
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
    return result;
  }

  // Sale operations
  Future<int> insertSale(Sale sale) async {
    final db = await database;
    final result = await db.transaction((txn) async {
      // Insert sale
      int saleId = await txn.insert('sales', sale.toMap());

      // Insert sale items with profit calculation
      for (var item in sale.items) {
        await txn.insert('sale_items', {...item.toMap(), 'saleId': saleId});
      }

      // Update customer debt if it's a credit sale
      if (sale.paymentType == 'credit' && sale.customerId != null) {
        await txn.rawUpdate(
          'UPDATE customers SET currentDebt = currentDebt + ? WHERE id = ?',
          [sale.netAmount, sale.customerId],
        );

        // Create a sale history entry for the customer
        await txn.insert(
          'sale_history',
          SaleHistory(
            customerId: sale.customerId!,
            saleId: saleId,
            amount: sale.netAmount,
            date: sale.date,
          ).toMap(),
        );
      }

      // Update medicine quantities
      for (var item in sale.items) {
        await txn.rawUpdate(
          'UPDATE medicines SET quantity = quantity - ? WHERE id = ?',
          [item.quantity, item.medicineId],
        );
      }

      return saleId;
    });
    notifyListeners();
    return result;
  }

  Future<List<Sale>> getAllSales() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('sales');
    return List.generate(maps.length, (i) {
      return Sale.fromMap(maps[i]);
    });
  }

  Future<List<SaleItem>> getSaleItems(int saleId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'sale_items',
      where: 'saleId = ?',
      whereArgs: [saleId],
    );
    return List.generate(maps.length, (i) {
      return SaleItem.fromMap(maps[i]);
    });
  }

  Future<List<SaleHistory>> getSaleHistory(int customerId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'sale_history',
      where: 'customerId = ?',
      whereArgs: [customerId],
    );
    return List.generate(maps.length, (i) {
      return SaleHistory.fromMap(maps[i]);
    });
  }

  // Purchase operations
  Future<int> insertPurchase(Purchase purchase) async {
    final db = await database;
    final result = await db.transaction((txn) async {
      // Insert purchase
      int purchaseId = await txn.insert('purchases', purchase.toMap());

      // Insert purchase items
      for (var item in purchase.items) {
        await txn.insert('purchase_items', {
          ...item.toMap(),
          'purchaseId': purchaseId,
        });

        // Update or insert medicine
        var existingMedicine = await txn.query(
          'medicines',
          where: 'id = ?',
          whereArgs: [item.medicineId],
        );

        if (existingMedicine.isNotEmpty) {
          // Update existing medicine quantity
          await txn.rawUpdate(
            'UPDATE medicines SET quantity = quantity + ? WHERE id = ?',
            [item.quantity, item.medicineId],
          );
        }
      }

      // Update supplier debt
      await txn.rawUpdate(
        'UPDATE suppliers SET totalDebt = totalDebt + ? WHERE id = ?',
        [purchase.remainingAmount, purchase.supplierId],
      );

      return purchaseId;
    });
    notifyListeners();
    return result;
  }

  Future<List<Purchase>> getAllPurchases() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('purchases');
    return List.generate(maps.length, (i) {
      return Purchase.fromMap(maps[i]);
    });
  }

  Future<List<PurchaseItem>> getPurchaseItems(int purchaseId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'purchase_items',
      where: 'purchaseId = ?',
      whereArgs: [purchaseId],
    );
    return List.generate(maps.length, (i) {
      return PurchaseItem.fromMap(maps[i]);
    });
  }

  // Payment operations
  Future<int> insertPayment(Payment payment) async {
    final db = await database;
    final result = await db.insert('payments', payment.toMap());
    notifyListeners();
    return result;
  }

  Future<List<Payment>> getPaymentsByCustomer(int customerId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'payments',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'date DESC',
    );
    return List.generate(maps.length, (i) {
      return Payment.fromMap(maps[i]);
    });
  }

  Future<List<Payment>> getAllPayments() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'payments',
      orderBy: 'date DESC',
    );
    return List.generate(maps.length, (i) {
      return Payment.fromMap(maps[i]);
    });
  }

  Future<int> deletePayment(int paymentId) async {
    final db = await database;
    final result = await db.transaction((txn) async {
      // Get payment details first
      final paymentMaps = await txn.query(
        'payments',
        where: 'id = ?',
        whereArgs: [paymentId],
      );

      if (paymentMaps.isEmpty) {
        throw Exception('Payment not found');
      }

      final payment = Payment.fromMap(paymentMaps.first);

      // Update customer debt (add the payment amount back to debt)
      await txn.rawUpdate(
        'UPDATE customers SET currentDebt = currentDebt + ? WHERE id = ?',
        [payment.amount, payment.customerId],
      );

      // Delete the payment
      await txn.delete('payments', where: 'id = ?', whereArgs: [paymentId]);

      return paymentId;
    });

    notifyListeners();
    return result;
  }

  // Delete sale operation
  Future<int> deleteSale(int saleId) async {
    final db = await database;
    final result = await db.transaction((txn) async {
      // Get sale details first
      final saleMaps = await txn.query(
        'sales',
        where: 'id = ?',
        whereArgs: [saleId],
      );

      if (saleMaps.isEmpty) {
        throw Exception('Sale not found');
      }

      final sale = Sale.fromMap(saleMaps.first);

      // If it's a credit sale, update customer debt
      if (sale.paymentType == 'credit' && sale.customerId != null) {
        await txn.rawUpdate(
          'UPDATE customers SET currentDebt = currentDebt - ? WHERE id = ?',
          [sale.netAmount, sale.customerId],
        );

        // Delete sale history entries
        await txn.delete(
          'sale_history',
          where: 'saleId = ?',
          whereArgs: [saleId],
        );
      }

      // Get sale items to restore medicine quantities
      final saleItems = await txn.query(
        'sale_items',
        where: 'saleId = ?',
        whereArgs: [saleId],
      );

      // Restore medicine quantities
      for (var itemMap in saleItems) {
        final item = SaleItem.fromMap(itemMap);
        await txn.rawUpdate(
          'UPDATE medicines SET quantity = quantity + ? WHERE id = ?',
          [item.quantity, item.medicineId],
        );
      }

      // Delete sale items
      await txn.delete('sale_items', where: 'saleId = ?', whereArgs: [saleId]);

      // Delete the sale
      await txn.delete('sales', where: 'id = ?', whereArgs: [saleId]);

      return saleId;
    });

    notifyListeners();
    return result;
  }

  // Closed Year CRUD operations
  Future<int> insertClosedYear(ClosedYear closedYear) async {
    final db = await database;
    final result = await db.insert('closed_years', closedYear.toMap());
    notifyListeners();
    return result;
  }

  Future<List<ClosedYear>> getAllClosedYears() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'closed_years',
      orderBy: 'year DESC',
    );
    return List.generate(maps.length, (i) {
      return ClosedYear.fromMap(maps[i]);
    });
  }

  Future<ClosedYear?> getClosedYear(int year) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'closed_years',
      where: 'year = ?',
      whereArgs: [year],
    );
    if (maps.isNotEmpty) {
      return ClosedYear.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Sale>> getSalesForYear(int year) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'sales',
      where: 'strftime("%Y", date) = ?',
      whereArgs: [year.toString()],
    );
    return List.generate(maps.length, (i) {
      return Sale.fromMap(maps[i]);
    });
  }

  Future<List<Payment>> getPaymentsForYear(int year) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'payments',
      where: 'strftime("%Y", date) = ?',
      whereArgs: [year.toString()],
    );
    return List.generate(maps.length, (i) {
      return Payment.fromMap(maps[i]);
    });
  }

  // Archive sales to closed year (store in separate table)
  Future<void> archiveSalesToClosedYear(int year, List<Sale> sales) async {
    final db = await database;
    
    // Create archived_sales table if it doesn't exist
    await db.execute('''
      CREATE TABLE IF NOT EXISTS archived_sales (
        id INTEGER PRIMARY KEY,
        year INTEGER NOT NULL,
        sale_id INTEGER NOT NULL,
        customer_id INTEGER,
        patient_name TEXT,
        total_amount REAL NOT NULL,
        discount REAL NOT NULL,
        net_amount REAL NOT NULL,
        payment_type TEXT NOT NULL,
        date TEXT NOT NULL,
        notes TEXT
      )
    ''');
    
    // Create archived_sale_items table if it doesn't exist
    await db.execute('''
      CREATE TABLE IF NOT EXISTS archived_sale_items (
        id INTEGER PRIMARY KEY,
        year INTEGER NOT NULL,
        archived_sale_id INTEGER NOT NULL,
        medicine_id INTEGER NOT NULL,
        medicine_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        total_price REAL NOT NULL,
        profit REAL NOT NULL
      )
    ''');
    
    // Archive each sale and its items
    for (var sale in sales) {
      final archivedSaleId = await db.insert('archived_sales', {
        'year': year,
        'sale_id': sale.id,
        'customer_id': sale.customerId,
        'patient_name': sale.patientName,
        'total_amount': sale.totalAmount,
        'discount': sale.discount,
        'net_amount': sale.netAmount,
        'payment_type': sale.paymentType,
        'date': sale.date,
        'notes': sale.notes,
      });
      
      // Archive sale items
      final items = await getSaleItems(sale.id!);
      for (var item in items) {
        await db.insert('archived_sale_items', {
          'year': year,
          'archived_sale_id': archivedSaleId,
          'medicine_id': item.medicineId,
          'medicine_name': item.medicineName,
          'quantity': item.quantity,
          'unit_price': item.unitPrice,
          'total_price': item.totalPrice,
          'profit': item.profit,
        });
      }
    }
  }

  // Archive payments to closed year
  Future<void> archivePaymentsToClosedYear(int year, List<Payment> payments) async {
    final db = await database;
    
    // Create archived_payments table if it doesn't exist
    await db.execute('''
      CREATE TABLE IF NOT EXISTS archived_payments (
        id INTEGER PRIMARY KEY,
        year INTEGER NOT NULL,
        payment_id INTEGER NOT NULL,
        customer_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT
      )
    ''');
    
    // Archive each payment
    for (var payment in payments) {
      await db.insert('archived_payments', {
        'year': year,
        'payment_id': payment.id,
        'customer_id': payment.customerId,
        'amount': payment.amount,
        'date': payment.date,
        'notes': payment.notes,
      });
    }
  }

  // Delete sales for a specific year
  Future<void> deleteSalesForYear(int year) async {
    final db = await database;
    
    // Get all sale IDs for the year
    final sales = await getSalesForYear(year);
    
    // Delete sale items first (foreign key constraint)
    for (var sale in sales) {
      await db.delete(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: [sale.id],
      );
    }
    
    // Delete sales
    await db.delete(
      'sales',
      where: 'strftime("%Y", date) = ?',
      whereArgs: [year.toString()],
    );
    
    notifyListeners();
  }

  // Delete payments for a specific year
  Future<void> deletePaymentsForYear(int year) async {
    final db = await database;
    await db.delete(
      'payments',
      where: 'strftime("%Y", date) = ?',
      whereArgs: [year.toString()],
    );
    notifyListeners();
  }

  // Get archived sales for a specific year
  Future<List<Map<String, dynamic>>> getArchivedSalesForYear(int year) async {
    final db = await database;
    final sales = await db.query(
      'archived_sales',
      where: 'year = ?',
      whereArgs: [year],
      orderBy: 'date DESC',
    );
    
    // Get items for each sale
    List<Map<String, dynamic>> salesWithItems = [];
    for (var sale in sales) {
      final items = await db.query(
        'archived_sale_items',
        where: 'archived_sale_id = ?',
        whereArgs: [sale['id']],
      );
      
      Map<String, dynamic> saleWithItems = Map.from(sale);
      saleWithItems['items'] = items;
      salesWithItems.add(saleWithItems);
    }
    
    return salesWithItems;
  }

  // Get archived payments for a specific year
  Future<List<Map<String, dynamic>>> getArchivedPaymentsForYear(int year) async {
    final db = await database;
    return await db.query(
      'archived_payments',
      where: 'year = ?',
      whereArgs: [year],
      orderBy: 'date DESC',
    );
  }

  
  // Public notifier to safely inform listeners without exposing protected members
  void broadcastChange() {
    notifyListeners();
  }
}
