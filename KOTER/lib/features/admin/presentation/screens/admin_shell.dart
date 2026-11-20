import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/koter_api.dart';
import '../../../../shared/widgets/koter_ui.dart';

class AdminShell extends ConsumerStatefulWidget{const AdminShell({super.key});@override ConsumerState<AdminShell> createState()=>_AdminShellState();}
class _AdminShellState extends ConsumerState<AdminShell>{
 int index=0,refresh=0;
 @override Widget build(BuildContext context){final api=ref.watch(apiProvider);return Scaffold(appBar:AppBar(title:const Text('KOTER • Admin'),actions:[IconButton(onPressed:()=>setState(()=>refresh++),icon:const Icon(Icons.refresh))]),body:[_overview(api),_approval(api),_users(api),_transactions(api),_settings(api)][index],bottomNavigationBar:NavigationBar(selectedIndex:index,onDestinationSelected:(i)=>setState(()=>index=i),destinations:const [NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'Beranda'),NavigationDestination(icon:Icon(Icons.fact_check_outlined),label:'Approval'),NavigationDestination(icon:Icon(Icons.people_outline),label:'Pengguna'),NavigationDestination(icon:Icon(Icons.receipt_long_outlined),label:'Transaksi'),NavigationDestination(icon:Icon(Icons.settings_outlined),label:'Laporan')]));}
 Widget _overview(KoterApi api)=>KoterAsync<Map<String,dynamic>>(key:ValueKey('admin$refresh'),future:api.adminStats(),builder:(ctx,d)=>ListView(padding:const EdgeInsets.all(18),children:[const Text('KOTER CONTROL CENTER',style:TextStyle(letterSpacing:2,color:Colors.deepPurpleAccent)),const SizedBox(height:8),const Text('Dashboard admin',style:TextStyle(fontSize:27,fontWeight:FontWeight.w900)),const SizedBox(height:17),Row(children:[Expanded(child:KoterMetric(label:'Pengguna',value:'${d['users']}',icon:Icons.people)),Expanded(child:KoterMetric(label:'Organizer',value:'${d['organizers']}',icon:Icons.business))]),Row(children:[Expanded(child:KoterMetric(label:'Event',value:'${d['events']}',icon:Icons.event)),Expanded(child:KoterMetric(label:'Tiket terjual',value:'${d['tickets_sold']}',icon:Icons.confirmation_number))]),KoterMetric(label:'Total transaksi berhasil',value:money(d['revenue_idr']),icon:Icons.payments_outlined),const SizedBox(height:18),KoterButton(text:'Tinjau pengajuan',onPressed:()=>setState(()=>index=1),icon:Icons.fact_check)]));

  Widget _approval(KoterApi api) {
    return ListView(
      padding: const EdgeInsets.all(13),
      children: [
        const Text(
          'Verifikasi penyelenggara',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        KoterAsync<List<Map<String, dynamic>>>(
          key: ValueKey('organizers$refresh'),
          future: api.organizers(),
          builder: (ctx, organizers) {
            final pending = organizers.where(
              (organizer) => organizer['status'] == 'pending',
            );
            return Column(
              children: pending.map<Widget>((organizer) {
                return Card(
                  child: ListTile(
                    title: Text('${organizer['legal_name']}'),
                    subtitle: Text(
                      'Kontak: ${organizer['contact_email'] ?? '-'}',
                    ),
                    trailing: PopupMenuButton<bool>(
                      onSelected: (approved) => _reviewOrganizer(
                        api,
                        '${organizer['id']}',
                        approved,
                      ),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: true,
                          child: Text('Verifikasi'),
                        ),
                        PopupMenuItem(value: false, child: Text('Tolak')),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 19),
        const Text(
          'Persetujuan event',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        KoterAsync<List<Map<String, dynamic>>>(
          key: ValueKey('events$refresh'),
          future: api.pendingEvents(),
          builder: (ctx, events) {
            return Column(
              children: events.map<Widget>((event) {
                final organizer = event['organizers'] as Map?;
                return Card(
                  child: ListTile(
                    title: Text('${event['title']}'),
                    subtitle: Text(
                      '${event['venue']} • ${dateText(event['starts_at'])}\n'
                      'Organizer: ${organizer?['legal_name'] ?? '-'}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<bool>(
                      onSelected: (approved) => _reviewEvent(
                        api,
                        '${event['id']}',
                        approved,
                      ),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: true,
                          child: Text('Setujui'),
                        ),
                        PopupMenuItem(value: false, child: Text('Tolak')),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

 Widget _users(KoterApi api)=>KoterAsync<List<Map<String,dynamic>>>(key:ValueKey('users$refresh'),future:api.users(),builder:(ctx,items)=>ListView(children:items.map((p)=>Card(child:ListTile(leading:const Icon(Icons.person_outline),title:Text('${p['full_name']}'),subtitle:Text('Role: ${p['role']} • ${p['is_active']==true?'Aktif':'Nonaktif'}'),trailing:PopupMenuButton<bool>(onSelected:(enabled)async{try{await api.setAccountActive('${p['id']}',enabled);if(mounted){message(context,enabled?'Akun diaktifkan':'Akun dinonaktifkan');setState(()=>refresh++);}}catch(e){if(mounted)message(context,friendlyError(e),error:true);}},itemBuilder:(_)=>[PopupMenuItem(value:p['is_active']!=true,child:Text(p['is_active']==true?'Nonaktifkan akun':'Aktifkan akun'))])))).toList()));
 Widget _transactions(KoterApi api)=>KoterAsync<List<Map<String,dynamic>>>(key:ValueKey('tx$refresh'),future:api.transactions(),builder:(ctx,items)=>ListView(children:items.map((o)=>Card(child:ListTile(title:Text('Order ${'${o['id']}'.substring(0,8)}'),subtitle:Text('${o['status']} • ${dateText(o['created_at'])}'),trailing:Text(money(o['total_idr']))))).toList()));
 Widget _settings(KoterApi api) => ListView(
  padding: const EdgeInsets.all(20),children:[
   const Text('Pengaturan dan laporan',style:TextStyle(fontSize:23,fontWeight:FontWeight.w900)),
   const SizedBox(height:18),
   const Card(child:ListTile(leading:Icon(Icons.analytics_outlined),title:Text('Laporan platform'),subtitle:Text('Ringkasan statistik tersedia pada dashboard.'))),
   const Card(child:ListTile(leading:Icon(Icons.security_outlined),title:Text('Audit log'),subtitle:Text('Setiap tindakan persetujuan dicatat di database.'))),
   const SizedBox(height:14),
   OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>KoterPage(title:'Audit log',child:KoterAsync<List<Map<String,dynamic>>>(future:api.auditLogs(),builder:(ctx,rows)=>ListView(children:[for(final r in rows)Card(child:ListTile(title:Text('${r['operation']}'),subtitle:Text('${r['entity_type']} • ${dateText(r['created_at'])}')))]))))),icon:const Icon(Icons.history),label:const Text('Lihat audit log')),
   OutlinedButton.icon(onPressed:()=>_addCategory(api),icon:const Icon(Icons.category_outlined),label:const Text('Tambah kategori event')),
   OutlinedButton.icon(onPressed:()=>_serviceFee(api),icon:const Icon(Icons.price_change_outlined),label:const Text('Atur biaya layanan')),
   OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>KoterPage(title:'Laporan & pengaduan',child:KoterAsync<List<Map<String,dynamic>>>(future:api.reports(),builder:(ctx,rows)=>ListView(children:[for(final r in rows)Card(child:ListTile(title:Text('${r['reason']}'),subtitle:Text('Status: ${r['status']}'),trailing:PopupMenuButton<String>(onSelected:(status)async{try{await api.reviewReport('${r['id']}',status);if(ctx.mounted)message(ctx,'Status laporan diperbarui');}catch(e){if(ctx.mounted)message(ctx,friendlyError(e),error:true);}},itemBuilder:(_)=>const [PopupMenuItem(value:'reviewing',child:Text('Ditinjau')),PopupMenuItem(value:'resolved',child:Text('Selesai')),PopupMenuItem(value:'dismissed',child:Text('Abaikan'))])))]))))),icon:const Icon(Icons.flag_outlined),label:const Text('Laporan & pengaduan')),
   const SizedBox(height:14),
   OutlinedButton.icon(
    onPressed:()=>Navigator.push(context,MaterialPageRoute(
     builder:(_)=>KoterPage(title:'Pengajuan refund',child:KoterAsync<List<Map<String,dynamic>>>(
      future:api.refunds(),
      builder:(ctx,items)=>ListView(children:[
       for(final r in items)Card(child:ListTile(
        title:Text('Order: ${r['order_id']}'),subtitle:Text('${r['reason']}'),
        trailing:PopupMenuButton<bool>(
         onSelected:(yes)async{try{await api.reviewRefund('${r['id']}',yes);if(ctx.mounted)message(ctx,'Pengajuan ditinjau. Buka ulang untuk pembaruan.');}catch(e){if(ctx.mounted)message(ctx,friendlyError(e),error:true);}},
         itemBuilder:(_)=>const [PopupMenuItem(value:true,child:Text('Setujui peninjauan')),PopupMenuItem(value:false,child:Text('Tolak'))],
        ),
       )),
      ]),
     )),
    )),
    icon:const Icon(Icons.assignment_return_outlined),label:const Text('Tinjau pengajuan refund'),
   ),
   const SizedBox(height:17),const Text('Pembayaran simulasi',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
   const SizedBox(height:10),const Text('Matikan mode simulasi sebelum membuka pembayaran produksi.',style:TextStyle(color:Colors.grey)),
   const SizedBox(height:10),
   OutlinedButton(onPressed:()=>_toggleSimulation(api,false),child:const Text('Nonaktifkan pembayaran simulasi')),
   OutlinedButton(onPressed:()=>_toggleSimulation(api,true),child:const Text('Aktifkan pembayaran simulasi')),
   const SizedBox(height:25),KoterButton(text:'Logout',icon:Icons.logout,onPressed:()=>api.signOut()),
  ],
 );
 Future<void> _addCategory(KoterApi api) async {
  final name=TextEditingController(),slug=TextEditingController();
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Kategori baru'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:name,decoration:const InputDecoration(labelText:'Nama kategori')),const SizedBox(height:10),TextField(controller:slug,decoration:const InputDecoration(labelText:'Slug (huruf kecil, tanda -)'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Simpan'))]));
  if(ok!=true)return;
  try{await api.addCategory(name.text,slug.text);if(mounted)message(context,'Kategori berhasil dibuat');}catch(e){if(mounted)message(context,friendlyError(e),error:true);}
 }
 Future<void> _serviceFee(KoterApi api) async {
  final controller=TextEditingController(text:'0');
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Biaya layanan'),content:TextField(controller:controller,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Nominal Rp')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Simpan'))]));
  if(ok!=true)return;
  final amount=int.tryParse(controller.text);if(amount==null){message(context,'Nominal harus angka',error:true);return;}
  try{await api.setServiceFee(amount);if(mounted)message(context,'Biaya layanan tersimpan. Biaya belum diterapkan pada checkout demo.');}catch(e){if(mounted)message(context,friendlyError(e),error:true);}
 }
 Future<void> _reviewOrganizer(KoterApi api,String id,bool approve)async{try{await api.reviewOrganizer(id,approve);if(mounted){message(context,approve?'Organizer diverifikasi':'Organizer ditolak');setState(()=>refresh++);}}catch(e){if(mounted)message(context,friendlyError(e),error:true);}}
 Future<void> _reviewEvent(KoterApi api,String id,bool approve)async{try{await api.reviewEvent(id,approve);if(mounted){message(context,approve?'Event dipublikasikan':'Event ditolak');setState(()=>refresh++);}}catch(e){if(mounted)message(context,friendlyError(e),error:true);}}
 Future<void> _toggleSimulation(KoterApi api,bool enabled)async{try{await api.simulationEnabled(enabled);if(mounted)message(context,enabled?'Simulasi aktif':'Simulasi dinonaktifkan');}catch(e){if(mounted)message(context,friendlyError(e),error:true);}}
}
