import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/koter_api.dart';
import '../../../../shared/widgets/koter_ui.dart';
class OrganizerShell extends ConsumerStatefulWidget{
    const OrganizerShell({
      super.key
  });
  @override ConsumerState<OrganizerShell> createState()=>_OrganizerShellState();
}
class _OrganizerShellState extends ConsumerState<OrganizerShell>{
  int index=0,
  refresh=0;
  final scanner=TextEditingController();
  bool cameraOpen=false;
  bool scanning=false;
  @override void dispose(){
    scanner.dispose();
    super.dispose();
  }
  @override Widget build(BuildContext context){
    final api=ref.watch(apiProvider);
      final pages=[_dashboard(api),
      _events(api),
      _checkIn(api),
    _account(api)];
        return Scaffold(appBar:AppBar(title:const Text('KOTER • Organizer'),
            actions:[IconButton(icon:const Icon(Icons.refresh),
      onPressed:()=>setState(()=>refresh++))]),
      body:pages[index],
        bottomNavigationBar:NavigationBar(selectedIndex:index,
        onDestinationSelected:(i)=>setState(()=>index=i),
            destinations:const[NavigationDestination(icon:Icon(Icons.dashboard_outlined),
          label:'Ringkasan'),
            NavigationDestination(icon:Icon(Icons.event_outlined),
          label:'Event'),
            NavigationDestination(icon:Icon(Icons.qr_code_scanner),
          label:'Check-in'),
            NavigationDestination(icon:Icon(Icons.business_outlined),
    label:'Profil')]));
  }
  Widget _dashboard(KoterApi api) => KoterAsync<Map<String,
    dynamic>>(key: ValueKey('stats$refresh'),
    future: api.organizerStats(),
      builder:(ctx,
      stats) => ListView(padding: const EdgeInsets.all(18),
          children:[const Text('ORGANIZER SPACE',
            style:TextStyle(color:Colors.deepPurpleAccent,
        letterSpacing:2)),
        const SizedBox(height:9),
          const Text('Dashboard',
            style:TextStyle(fontSize:28,
        fontWeight:FontWeight.w900)),
        const SizedBox(height:18),
                Row(children:[Expanded(child:KoterMetric(label:'Event',
                value:'${stats['events']}',
            icon:Icons.event)),
                Expanded(child:KoterMetric(label:'Tiket terjual',
                value:'${stats['tickets_sold']}',
            icon:Icons.confirmation_number)),
        ]),
          KoterMetric(label:'Pendapatan tiket',
          value:money(stats['revenue_idr']),
        icon:Icons.payments),
        const SizedBox(height:16),
            OutlinedButton.icon(onPressed:() => Navigator.push(context,
                MaterialPageRoute(builder:(_) => KoterPage(title:'Laporan penjualan',
                child:KoterAsync<List<Map<String,
                  dynamic>>>(future:api.salesReport(),
                    builder:(ctx,
                          rows)=>ListView(children:[for(final r in rows)Card(child:ListTile(title:Text('${r['event_title']}'),
                          subtitle:Text('${r['ticket_type']} • ${r['sold']} tiket'),
                          trailing:Text(money(r['revenue_idr'])),
                      )),
                  ]),
                ),
              ),
          )),
          icon:const Icon(Icons.bar_chart),
          label:const Text('Laporan penjualan'),
        ),
        const SizedBox(height:22),
          KoterButton(text:'Buat event baru',
          icon:Icons.add,
        onPressed:()=>_editEvent(api)),
      ],
    ),
  );
        Widget _events(KoterApi api)=>Column(children:[Padding(padding:const EdgeInsets.all(14),
          child:KoterButton(text:'Buat event',
          icon:Icons.add,
      onPressed:()=>_editEvent(api))),
        Expanded(child:KoterAsync<List<Map<String,
          dynamic>>>(key:ValueKey('events$refresh'),
          future:api.events(mine:true),
          empty:'Belum ada event. Buat event pertamamu.',
            builder:(ctx,
              list)=>ListView(children:list.map((e){
                final types=List<Map<String,
                dynamic>>.from(e['ticket_types']??[]);
                    return Card(child:Padding(padding:const EdgeInsets.all(13),
                      child:Column(crossAxisAlignment:CrossAxisAlignment.start,
                          children:[Text('${e['title']}',
                            style:const TextStyle(fontWeight:FontWeight.w800,
                        fontSize:16)),
                        const SizedBox(height:6),
                        Text('${e['venue']} • ${dateText(e['starts_at'])}'),
                        Text('Status: ${e['status']} • ${types.length} kategori tiket'),
                        const SizedBox(height:10),
                          Wrap(spacing:8,
                                children:[if(e['status']=='draft'||e['status']=='rejected')OutlinedButton(onPressed:()=>_editEvent(
                                api,
                              event:e),
                            child:const Text('Edit')),
                                if(e['status']=='draft'||e['status']=='rejected')OutlinedButton(onPressed:()=>_ticketType(
                                api,
                              '${e['id']}'),
                            child:const Text('Tambah tiket')),
                                if(e['status']=='draft'||e['status']=='rejected')FilledButton(onPressed:()=>_submit(api,
                              '${e['id']}'),
                child:const Text('Ajukan'))])])));
  }).toList())))]);
    Widget _checkIn(KoterApi api)=>ListView(padding:const EdgeInsets.all(20),
        children:[const Icon(Icons.qr_code_scanner,
        size:70,
      color:Colors.deepPurpleAccent),
      const SizedBox(height:12),
        const Text('Validasi tiket',
        textAlign:TextAlign.center,
          style:TextStyle(fontSize:25,
      fontWeight:FontWeight.w900)),
      const SizedBox(height:12),
        const Text('Masukkan token QR tiket untuk memvalidasi satu kali check-in. Gunakan kamera atau masukkan token QR secara manual. Tiket hanya dapat dipakai satu kali.',
      textAlign:TextAlign.center),
      const SizedBox(height:20),
        if(cameraOpen)SizedBox(height:270,
          child:MobileScanner(onDetect:(capture)async{
            if(scanning)return;
            final token=capture.barcodes.firstOrNull?.rawValue;
            if(token==null)return;
            scanning=true;
            try{
              final result=await api.checkIn(token);
                if(mounted)message(context,
              result);
            }catch(e){
                if(mounted)message(context,
                friendlyError(e),
              error:true);
            }finally{
              await Future<void>.delayed(const Duration(seconds:2));
              scanning=false;
            }
      })),
        OutlinedButton.icon(onPressed:()=>setState(()=>cameraOpen=!cameraOpen),
        icon:Icon(cameraOpen?Icons.videocam_off:Icons.camera_alt),
      label:Text(cameraOpen?'Matikan kamera':'Scan dengan kamera')),
      const SizedBox(height:14),
        TextField(controller:scanner,
          decoration:const InputDecoration(labelText:'Token QR tiket',
      prefixIcon:Icon(Icons.key))),
      const SizedBox(height:14),
        KoterButton(text:'Validasi & check-in',
        onPressed:()async{
          if(scanner.text.trim().isEmpty){
              message(context,
              'Masukkan token tiket',
            error:true);
            return;
          }
          try{
            final result=await api.checkIn(scanner.text.trim());
            if(mounted){
                message(context,
              result);
              scanner.clear();
              setState(()=>refresh++);
            }
          }catch(e){
              if(mounted)message(context,
              friendlyError(e),
            error:true);
          }
  })]);
  Widget _account(KoterApi api)=>KoterAsync<Map<String,
    dynamic>?>(key:ValueKey('account$refresh'),
    future:api.myOrganizer(),
      builder:(ctx,
      org)=>ListView(padding:const EdgeInsets.all(20),
          children:[const Icon(Icons.business,
        size:60),
        const SizedBox(height:14),
          Text('${org?['legal_name']}',
          textAlign:TextAlign.center,
            style:const TextStyle(fontSize:21,
        fontWeight:FontWeight.w900)),
          Text('Status: ${org?['status']}',
        textAlign:TextAlign.center),
        const SizedBox(height:24),
          KoterButton(text:'Keluar',
          icon:Icons.logout,
  onPressed:()=>api.signOut())]));
    Future<void> _submit(KoterApi api,
  String id)async{
    try{
      await api.submitEvent(id);
      if(mounted){
          message(context,
        'Event dikirim untuk persetujuan admin');
        setState(()=>refresh++);
      }
    }catch(e){
        if(mounted)message(context,
        friendlyError(e),
      error:true);
    }
  }
    Future<void> _ticketType(KoterApi api,
  String eventId)async{
    final name=TextEditingController(text:'Regular'),
    price=TextEditingController(text:'100000'),
    cap=TextEditingController(text:'100');
    final form=GlobalKey<FormState>();
    if(!mounted)return;
      final ok=await showDialog<bool>(context:context,
        builder:(ctx)=>AlertDialog(title:const Text('Tambah kategori tiket'),
          content:Form(key:form,
              child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,
                  children:[KoterField(controller:name,
                label:'Kategori'),
                  KoterField(controller:price,
                  label:'Harga (Rp)',
                keyboardType:TextInputType.number),
                  KoterField(controller:cap,
                  label:'Kuota',
        keyboardType:TextInputType.number)]))),
            actions:[TextButton(onPressed:()=>Navigator.pop(ctx),
          child:const Text('Batal')),
              FilledButton(onPressed:()=>Navigator.pop(ctx,
            form.currentState!.validate()),
    child:const Text('Simpan'))]));
    if(ok!=true)return;
    try{
        await api.addTicketType(eventId,
        name.text,
        int.parse(price.text),
      int.parse(cap.text));
      if(mounted){
          message(context,
        'Kategori tiket ditambahkan');
        setState(()=>refresh++);
      }
    }catch(e){
        if(mounted)message(context,
        friendlyError(e),
      error:true);
    }
  }
    Future<void> _editEvent(KoterApi api,
    {
      Map<String,
      dynamic>? event
  })async{
    final title=TextEditingController(text:'${event?['title']??''}'),
    desc=TextEditingController(text:'${event?['description']??''}'),
    venue=TextEditingController(text:'${event?['venue']??''}'),
    address=TextEditingController(text:'${event?['address']??''}');
      DateTime starts=event==null?DateTime.now().add(const Duration(days:14)):DateTime.parse(
    '${event['starts_at']}').toLocal();
      DateTime ends=event==null?starts.add(const Duration(hours:4)):DateTime.parse('${event['ends_at']}').toLocal(
    );
    final form=GlobalKey<FormState>();
    bool sending=false;
    XFile? poster;
    String? categoryId;
    if(!mounted)return;
      await Navigator.push(context,
            MaterialPageRoute(builder:(ctx)=>StatefulBuilder(builder:(ctx,
            setInner)=>KoterPage(title:event==null?'Buat event':'Edit event',
              child:Form(key:form,
                child:ListView(padding:const EdgeInsets.all(18),
                    children:[KoterField(controller:title,
                  label:'Nama event'),
                    KoterField(controller:desc,
                    label:'Deskripsi',
                  minLines:3),
                  FutureBuilder<List<Map<String,
                    dynamic>>>(future:api.categories(),
                      builder:(ctx,
                    snapshot){
                        if(!snapshot.hasData)return const SizedBox(height:30,
                      child:Center(child:CircularProgressIndicator()));
                        return DropdownButtonFormField<String>(initialValue:categoryId,
                        decoration:const InputDecoration(labelText:'Kategori event'),
                            items:[for(final cat in snapshot.data!)DropdownMenuItem<String>(value:'${cat['id']}',
                        child:Text('${cat['name']}'))],
                      onChanged:(v)=>setInner(()=>categoryId=v));
                  }),
                  const SizedBox(height:12),
                    KoterField(controller:venue,
                  label:'Tempat / venue'),
                    KoterField(controller:address,
                  label:'Alamat'),
                      Card(child:ListTile(title:const Text('Tanggal & waktu mulai'),
                      subtitle:Text('$starts'),
                      trailing:const Icon(Icons.calendar_month),
                      onTap:()async{
                          final d=await showDatePicker(context:ctx,
                          firstDate:DateTime.now().subtract(const Duration(days:1)),
                          lastDate:DateTime.now().add(const Duration(days:1000)),
                        initialDate:starts);
                        if(d==null||!ctx.mounted)return;
                          final t=await showTimePicker(context:ctx,
                        initialTime:TimeOfDay.fromDateTime(starts));
                            if(t!=null)setInner(()=>starts=DateTime(d.year,
                            d.month,
                            d.day,
                            t.hour,
                        t.minute));
                  })),
                      Card(child:ListTile(title:const Text('Tanggal & waktu selesai'),
                      subtitle:Text('$ends'),
                      trailing:const Icon(Icons.calendar_month),
                      onTap:()async{
                          final d=await showDatePicker(context:ctx,
                          firstDate:DateTime.now().subtract(const Duration(days:1)),
                          lastDate:DateTime.now().add(const Duration(days:1000)),
                        initialDate:ends);
                        if(d==null||!ctx.mounted)return;
                          final t=await showTimePicker(context:ctx,
                        initialTime:TimeOfDay.fromDateTime(ends));
                            if(t!=null)setInner(()=>ends=DateTime(d.year,
                            d.month,
                            d.day,
                            t.hour,
                        t.minute));
                  })),
                  const SizedBox(height:12),
                    OutlinedButton.icon(onPressed:()async{
                        final picked=await ImagePicker().pickImage(source:ImageSource.gallery,
                        maxWidth:1600,
                      imageQuality:85);
                      if(picked!=null)setInner(()=>poster=picked);
                    },
                    icon:const Icon(Icons.image_outlined),
                  label:Text(poster?.name??'Pilih poster dari galeri')),
                  const SizedBox(height:12),
                    KoterButton(text:event==null?'Simpan draft event':'Simpan perubahan',
                    loading:sending,
                    onPressed:()async{
                      if(!form.currentState!.validate())return;
                      if(!ends.isAfter(starts)){
                          message(ctx,
                          'Waktu selesai harus setelah mulai',
                        error:true);
                        return;
                      }
                      setInner(()=>sending=true);
                      try{
                        if(event==null){
                          String? posterPath;
                          if(poster!=null){
                            final ext=poster!.name.toLowerCase().split('.').last;
                              final safeExt=['jpg',
                              'jpeg',
                              'png',
                            'webp'].contains(ext)?ext:'jpg';
                            posterPath='${api.uid}/${DateTime.now().microsecondsSinceEpoch}.$safeExt';
                            final data=await poster!.readAsBytes();
                              await Supabase.instance.client.storage.from('event-posters').uploadBinary(posterPath,
                              data,
                            fileOptions:FileOptions(contentType:safeExt=='png'?'image/png':safeExt=='webp'?'image/webp':'image/jpeg'));
                          }
                            await api.createEvent(title:title.text,
                            description:desc.text,
                            venue:venue.text,
                            address:address.text,
                            starts:starts,
                            ends:ends,
                            posterPath:posterPath,
                          categoryId:categoryId);
                        }else{
                            await api.editEvent('${event['id']}',
                            title:title.text,
                            description:desc.text,
                            venue:venue.text,
                            address:address.text,
                            starts:starts,
                          ends:ends);
                        }
                        if(ctx.mounted){
                          Navigator.pop(ctx);
                            message(context,
                          'Draft event berhasil disimpan');
                          setState(()=>refresh++);
                        }
                      }catch(e){
                          if(ctx.mounted)message(ctx,
                          friendlyError(e),
                        error:true);
                      }finally{
                        if(ctx.mounted)setInner(()=>sending=false);
                      }
    })]))))));
  }
}
