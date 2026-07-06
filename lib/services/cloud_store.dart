import 'package:cloud_firestore/cloud_firestore.dart';

class CloudStore {
  static CollectionReference<Map<String, dynamic>> _appCollection(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('app');

  static DocumentReference<Map<String, dynamic>> profileDoc(String uid) =>
      _appCollection(uid).doc('profile');

  static DocumentReference<Map<String, dynamic>> financeDoc(String uid) =>
      _appCollection(uid).doc('finance');

  static DocumentReference<Map<String, dynamic>> categoriesDoc(String uid) =>
      _appCollection(uid).doc('categories');

  static DocumentReference<Map<String, dynamic>> budgetsDoc(String uid) =>
      _appCollection(uid).doc('budgets');
}
