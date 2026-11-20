import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/koter_api.dart';
import '../../../../core/services/supabase_bootstrap.dart';
import '../../../../shared/widgets/koter_ui.dart';
import '../../../customer/presentation/screens/customer_shell.dart';
import '../../../organizer/presentation/screens/organizer_shell.dart';
import '../../../admin/presentation/screens/admin_shell.dart';
class AuthGate extends ConsumerStatefulWidget {
    const AuthGate({
      super.key
  });
  @override ConsumerState<AuthGate> createState()=>_AuthGateState();
}
class _AuthGateState extends ConsumerState<AuthGate> {
  StreamSubscription<AuthState>? subscription;
  int revision=0;
  @override void initState(){
    super.initState();
    if(SupabaseBootstrap.configured){
        subscription=Supabase.instance.client.auth.onAuthStateChange.listen((_){
          if(mounted)setState(()=>revision++);
      });
    }
  }
  @override void dispose(){
    subscription?.cancel();
    super.dispose();
  }
  @override Widget build(BuildContext context){
    if(!SupabaseBootstrap.configured)return const ConfigurationScreen();
    if(Supabase.instance.client.auth.currentUser==null)return const AuthScreen();
    return KoterAsync<Map<String,
      dynamic>>(key:ValueKey('${Supabase.instance.client.auth.currentUser?.id}-$revision'),
      future:ref.read(apiProvider).profile(),
        builder:(context,
      p){
          if(p['is_active']!=true)return KoterPage(title:'Akun nonaktif',
              child:Center(child:KoterButton(text:'Keluar',
        onPressed:()=>ref.read(apiProvider).signOut())));
        switch(p['role']){
          case 'admin':return const AdminShell();
          case 'organizer':return const OrganizerShell();
          default:return const CustomerShell();
        }
    });
  }
}
class ConfigurationScreen extends StatelessWidget {
    const ConfigurationScreen({
      super.key
  });
          @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Center(child:ConstrainedBox(
          constraints:const BoxConstraints(maxWidth:490),
            child:Padding(padding:const EdgeInsets.all(24),
              child:Column(mainAxisSize:MainAxisSize.min,
                  children:[const Icon(Icons.settings_applications,
                  size:62,
                color:Colors.deepPurpleAccent),
                const SizedBox(height:18),
                  const Text('KOTER.',
                    style:TextStyle(fontSize:32,
                fontWeight:FontWeight.w900)),
                const SizedBox(height:14),
                  const Text('Konfigurasi Supabase belum tersedia',
                    style:TextStyle(fontSize:18,
                  fontWeight:FontWeight.w800),
                textAlign:TextAlign.center),
                const SizedBox(height:12),
                  const Text('Jalankan Flutter dengan --dart-define-from-file=env.json setelah membuat project Supabase dan menjalankan migrasi SQL. Lihat README.md.',
  textAlign:TextAlign.center)]))))));
}
class AuthScreen extends ConsumerStatefulWidget {
    const AuthScreen({
      super.key
  });
  @override ConsumerState<AuthScreen> createState()=>_AuthScreenState();
}
class _AuthScreenState extends ConsumerState<AuthScreen> {
  final form=GlobalKey<FormState>();
  final email=TextEditingController();
  final password=TextEditingController();
  final name=TextEditingController();
  bool register=false,
  busy=false;
  @override void dispose(){
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }
  Future<void> submit() async {
    if(!form.currentState!.validate())return;
    setState(()=>busy=true);
    try {
      final auth=Supabase.instance.client.auth;
      if(register){
          await auth.signUp(email:email.text.trim(),
          password:password.text,
          data:{
            'full_name':name.text.trim()
        });
          if(mounted)message(context,
        'Registrasi berhasil. Verifikasi email jika diwajibkan, lalu login.');
      } else {
          await auth.signInWithPassword(email:email.text.trim(),
        password:password.text);
      }
    } catch(e){
        if(mounted)message(context,
        friendlyError(e),
      error:true);
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }
          @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Center(child:ConstrainedBox(
          constraints:const BoxConstraints(maxWidth:480),
            child:SingleChildScrollView(padding:const EdgeInsets.all(25),
              child:Form(key:form,
                child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,
                    children:[const Text('KOTER.',
                      style:TextStyle(fontWeight:FontWeight.w900,
                  fontSize:42)),
                    const Text('KONSER TERNATE',
                      style:TextStyle(letterSpacing:2,
                  color:Colors.deepPurpleAccent)),
                  const SizedBox(height:33),
                    Text(register?'Buat akun baru':'Selamat datang kembali',
                      style:const TextStyle(fontWeight:FontWeight.w900,
                  fontSize:24)),
                  const SizedBox(height:9),
                  const Text('Temukan, pesan, dan nikmati konser di Ternate.'),
                  const SizedBox(height:25),
                    if(register)KoterField(controller:name,
                  label:'Nama lengkap'),
                    KoterField(controller:email,
                    label:'Email',
                    keyboardType:TextInputType.emailAddress,
                  validator:(v)=>RegExp(r'^[^@ ]+@[^@ ]+\.[^@ ]+$').hasMatch(v??'')?null:'Email tidak valid'),
                    KoterField(controller:password,
                    label:'Password',
                    obscure:true,
                  validator:(v)=>(v??'').length>=6?null:'Minimal 6 karakter'),
                    KoterButton(text:register?'Daftar':'Masuk',
                    onPressed:submit,
                    loading:busy,
                  icon:Icons.login),
                    TextButton(onPressed:busy?null:()=>setState(()=>register=!register),
                  child:Text(register?'Sudah punya akun? Login':'Belum punya akun? Daftar')),
                    const Text('Pendaftaran langsung membuat akun Customer. Pengajuan Organizer dilakukan dari profil. Role Admin hanya ditetapkan pengelola sistem.',
                    textAlign:TextAlign.center,
                      style:TextStyle(fontSize:11,
                  color:Colors.grey)),
  ])))))));
}
