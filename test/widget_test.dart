import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koter/features/authentication/presentation/screens/auth_gate.dart';

void main(){
 testWidgets('Configuration view is understandable without credentials',(tester)async{
  await tester.pumpWidget(const MaterialApp(home:ConfigurationScreen()));
  expect(find.text('KOTER.'),findsOneWidget);
  expect(find.text('Konfigurasi Supabase belum tersedia'),findsOneWidget);
 });
}
