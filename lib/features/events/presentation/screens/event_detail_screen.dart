import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/koter_api.dart';
import '../../../../shared/widgets/koter_ui.dart';
import '../../../transactions/presentation/screens/checkout_screen.dart';
class EventDetailScreen extends ConsumerStatefulWidget {
    const EventDetailScreen({
      super.key,
      required this.event
  });
  final Map<String,
  dynamic> event;
  @override ConsumerState<EventDetailScreen> createState()=>_EventDetailScreenState();
}
class _EventDetailScreenState extends ConsumerState<EventDetailScreen>{
  bool fav=false;
  @override Widget build(BuildContext context){
    final e=widget.event;
    final types=List<Map<String,
    dynamic>>.from(e['ticket_types']??[]);
      return KoterPage(title:'Detail event',
          actions:[IconButton(onPressed:()async{
            try{
                await ref.read(apiProvider).favorite('${e['id']}',
              !fav);
              setState(()=>fav=!fav);
                if(context.mounted)message(context,
              fav?'Ditambahkan ke favorit':'Dihapus dari favorit');
            }catch(x){
                if(context.mounted)message(context,
                friendlyError(x),
              error:true);
            }
          },
      icon:Icon(fav?Icons.favorite:Icons.favorite_border))],
        child:ListView(padding:const EdgeInsets.all(18),
            children:[ClipRRect(borderRadius:BorderRadius.circular(20),
                child:e['poster_path']!=null?Image.network(Supabase.instance.client.storage.from('event-posters').getPublicUrl(
              '${e['poster_path']}'),
              height:215,
              width:double.infinity,
              fit:BoxFit.cover,
                errorBuilder:(_,
                __,
                ___)=>Image.asset('assets/images/images (1).jpg',
                height:215,
                width:double.infinity,
              fit:BoxFit.cover)):Image.asset('assets/images/images (1).jpg',
              height:215,
              width:double.infinity,
          fit:BoxFit.cover)),
          const SizedBox(height:18),
            Text('${e['title']}',
              style:const TextStyle(fontSize:24,
          fontWeight:FontWeight.w900)),
          const SizedBox(height:9),
          Text('📅 ${dateText(e['starts_at'])}'),
          const SizedBox(height:7),
          Text('📍 ${e['venue']} • ${e['address']??'Ternate'}'),
          const SizedBox(height:20),
            const Text('Tentang event',
              style:TextStyle(fontSize:17,
          fontWeight:FontWeight.w800)),
          const SizedBox(height:9),
            Text('${e['description']}',
          style:const TextStyle(height:1.5)),
          const SizedBox(height:18),
            const Text('Kategori tiket',
              style:TextStyle(fontWeight:FontWeight.w900,
          fontSize:17)),
              for(final t in types)Card(child:ListTile(title:Text('${t['name']}'),
              subtitle:Text('Sisa kuota: ${(t['capacity'] as num)-(t['reserved'] as num)-(t['sold'] as num)}'),
          trailing:Text(money(t['price_idr'])))),
          const SizedBox(height:12),
            KoterButton(text:'Pilih tiket',
            onPressed:types.isEmpty?null:(){
                Navigator.push(context,
                    MaterialPageRoute(builder:(_)=>CheckoutScreen(event:e,
              types:types)));
          }),
            TextButton.icon(onPressed:()async{
              final c=TextEditingController();
                final reason=await showDialog<String>(context:context,
                  builder:(ctx)=>AlertDialog(title:const Text('Laporkan event'),
                    content:TextField(controller:c,
                  decoration:const InputDecoration(hintText:'Alasan laporan')),
                      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),
                    child:const Text('Batal')),
                        TextButton(onPressed:()=>Navigator.pop(ctx,
                      c.text.trim()),
              child:const Text('Kirim'))]));
              if(reason==null||reason.length<5)return;
              try{
                  await ref.read(apiProvider).reportEvent('${e['id']}',
                reason);
                  if(context.mounted)message(context,
                'Laporan terkirim');
              }catch(x){
                  if(context.mounted)message(context,
                  friendlyError(x),
                error:true);
              }
            },
            icon:const Icon(Icons.flag_outlined),
          label:const Text('Laporkan event')),
    ]));
  }
}
