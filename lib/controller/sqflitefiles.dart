import 'dart:developer';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Sqdatabase {
  Future<Database> createDatabase() async {
    Database db = await openDatabase(
      join(await getDatabasesPath(), "ShopOwner.DB"),
      version: 1,
      onCreate: (db, version) {
        db.execute(''' 
          create table Shopownertable(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            itemBrand TEXT,
            itemDescription TEXT,
            itemType TEXT,
            itemPrice TEXT,
            itemImagePath TEXT

          )
        ''');
      },
    );
    return db;
  }

  Future<void> inserData(Map<String, dynamic> obj) async {
    log("data insert");
    Database localDB = await createDatabase();

    localDB.insert(
      "Shopownertable",
      obj,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map>> getdata() async {
    Database localDB = await createDatabase();
    List<Map> list = await localDB.query("Shopownertable");
    return list;
  }

  // 🔹 Update product data
  Future<void> updateData(int id, Map<String, dynamic> updatedValues) async {
    Database localDB = await createDatabase();
    await localDB.update(
      "Shopownertable",
      updatedValues,
      where: "id = ?",
      whereArgs: [id],
    );
    log("Product with id $id updated");
  }

  // 🔹 Delete product by id
  Future<void> deleteData(int id) async {
    Database localDB = await createDatabase();
    await localDB.delete("Shopownertable", where: "id = ?", whereArgs: [id]);
    log("Product with id $id deleted");
  }
}
