import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/koter_api.dart';
import '../../../../shared/widgets/koter_ui.dart';
class CheckoutScreen extends ConsumerStatefulWidget {
    const CheckoutScreen({
      super.key,
      required this.event,
      required this.types
  });
  final Map<String,
  dynamic> event;
  final List<Map<String,
  dynamic>> types;
  @override ConsumerState<CheckoutScreen> createState()=>_CheckoutScreenState();
}
class _CheckoutScreenState extends ConsumerState<CheckoutScreen>{
  String? selected;
  int count=1;
  bool busy=false;
  @override Widget build(BuildContext context){
    selected??='${widget.types.first['id']}';
      final t=widget.types.firstWhere((x)=>x['id']==selected,
    orElse:()=>widget.types.first);
    final cost=(t['price_idr'] as num).toInt()*count;
      return KoterPage(title:'Checkout tiket',
        child:ListView(padding:const EdgeInsets.all(20),
            children:[Text('${widget.event['title']}',
              style:const TextStyle(fontSize:22,
          fontWeight:FontWeight.w900)),
          const SizedBox(height:18),
          const Text('Kategori tiket'),
          const SizedBox(height:8),
            DropdownButtonFormField<String>(initialValue:selected,
            isExpanded:true,
                items:[for(final type in widget.types)DropdownMenuItem(value:'${type['id']}',
            child:Text('${type['name']} • ${money(type['price_idr'])}'))],
          onChanged:(v)=>setState(()=>selected=v)),
          const SizedBox(height:17),
          const Text('Jumlah tiket'),
          const SizedBox(height:7),
                Row(children:[IconButton(onPressed:count>1?()=>setState(()=>count--):null,
              icon:const Icon(Icons.remove_circle_outline)),
                Text('$count',
              style:const TextStyle(fontSize:19)),
                IconButton(onPressed:count<10?()=>setState(()=>count++):null,
          icon:const Icon(Icons.add_circle_outline))]),
          const SizedBox(height:20),
              Card(child:Padding(padding:const EdgeInsets.all(18),
                child:Column(crossAxisAlignment:CrossAxisAlignment.start,
                  children:[const Text('Ringkasan pembayaran'),
                  const SizedBox(height:12),
                  Text('$count × ${money(t['price_idr'])}'),
                  const Divider(),
                    Text('Total: ${money(cost)}',
                      style:const TextStyle(fontSize:19,
                  fontWeight:FontWeight.w900)),
                  const SizedBox(height:8),
                    const Text('Metode: simulasi, tidak memotong saldo sungguhan.',
                      style:TextStyle(fontSize:12,
          color:Colors.grey))]))),
          const SizedBox(height:18),
            KoterButton(text:'Pesan & bayar simulasi',
            loading:busy,
            onPressed:()async{
              setState(()=>busy=true);
              try{
                final api=ref.read(apiProvider);
                  final orderId=await api.createOrder(selected!,
                count);
                if(!context.mounted)return;
                  final confirm=await showDialog<bool>(context:context,
                  barrierDismissible:false,
                    builder:(ctx)=>AlertDialog(title:const Text('Konfirmasi pembayaran demo'),
                    content:Text('Pesanan berhasil dibuat. Lanjutkan simulasi pembayaran ${money(cost)}?'),
                          actions:[TextButton(onPressed:()=>Navigator.pop(ctx,
                        false),
                      child:const Text('Nanti')),
                          FilledButton(onPressed:()=>Navigator.pop(ctx,
                        true),
                child:const Text('Bayar demo'))]));
                if(confirm==true){
                  await api.paySimulation(orderId);
                  if(context.mounted){
                      message(context,
                    'Pembayaran simulasi berhasil, tiket sudah terbit');
                      Navigator.pop(context,
                    true);
                  }
                }else if(context.mounted){
                    message(context,
                  'Pesanan tersimpan, kedaluwarsa dalam 15 menit');
                  Navigator.pop(context);
                }
              }catch(e){
                  if(context.mounted)message(context,
                  friendlyError(e),
                error:true);
              }finally{
                if(mounted)setState(()=>busy=false);
              }
    })]));
  }
}
