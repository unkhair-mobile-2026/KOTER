import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/theme/koter_theme.dart';
  String money(dynamic n) => NumberFormat.currency(locale:'id_ID',
  symbol:'Rp',
decimalDigits:0).format(num.tryParse('$n') ?? 0);
String dateText(dynamic value) {
  try {
      return DateFormat('EEE, dd MMM yyyy • HH:mm',
    'id_ID').format(DateTime.parse('$value').toLocal());
  } catch(_) {
    return '$value';
  }
}
  void message(BuildContext context,
  String value,
  {
    bool error=false
}) {
  if(!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value),
  backgroundColor:error?Colors.red.shade700:KoterColors.surfaceElevated));
}
  String friendlyError(Object error) => error.toString().replaceFirst(RegExp(r'^(PostgrestException|AuthException|Exception):?\s*'),
'');
class KoterPage extends StatelessWidget {
    const KoterPage({
      super.key,
      required this.title,
      required this.child,
      this.actions
  });
  final String title;
  final Widget child;
  final List<Widget>? actions;
      @override Widget build(BuildContext context) => Scaffold(appBar:AppBar(title:Text(title),
    actions:actions),
  body:SafeArea(child:child));
}
class KoterButton extends StatelessWidget {
    const KoterButton({
      super.key,
      required this.text,
      required this.onPressed,
      this.loading=false,
      this.icon
  });
  final String text;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
    @override Widget build(BuildContext context) => SizedBox(width:double.infinity,
      child:FilledButton.icon(onPressed:loading?null:onPressed,
        icon:loading?const SizedBox(width:17,
        height:17,
      child:CircularProgressIndicator(strokeWidth:2)):Icon(icon ?? Icons.arrow_forward),
        label:Padding(padding:const EdgeInsets.symmetric(vertical:13),
  child:Text(text))));
}
class KoterAsync<T> extends StatelessWidget {
    const KoterAsync({
      super.key,
      required this.future,
      required this.builder,
      this.empty='Belum ada data.'
  });
  final Future<T> future;
    final Widget Function(BuildContext,
  T) builder;
  final String empty;
    @override Widget build(BuildContext context) => FutureBuilder<T>(future:future,
      builder:(context,
    snapshot){
            if(snapshot.connectionState!=ConnectionState.done) return const Center(child:Padding(padding:EdgeInsets.all(
          36),
      child:CircularProgressIndicator()));
          if(snapshot.hasError)return Center(child:Padding(padding:const EdgeInsets.all(24),
            child:Text('Gagal memuat data: ${friendlyError(snapshot.error!)}',
      textAlign:TextAlign.center)));
      final data=snapshot.data;
            if(data==null ||(data is List && data.isEmpty))return Center(child:Padding(padding:const EdgeInsets.all(
          28),
            child:Text(empty,
            textAlign:TextAlign.center,
      style:const TextStyle(color:KoterColors.muted))));
        return builder(context,
      data);
  });
}
class KoterField extends StatelessWidget {
    const KoterField({
      super.key,
      required this.controller,
      required this.label,
      this.keyboardType,
      this.minLines=1,
      this.validator,
      this.obscure=false
  });
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final int minLines;
  final String? Function(String?)? validator;
  final bool obscure;
    @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:12),
      child:TextFormField(controller:controller,
      keyboardType:keyboardType,
      obscureText:obscure,
      maxLines:obscure?1:minLines,
      minLines:obscure?1:minLines,
      validator:validator ??(v)=>(v??'').trim().isEmpty?'$label wajib diisi':null,
  decoration:InputDecoration(labelText:label)));
}
class KoterMetric extends StatelessWidget {
    const KoterMetric({
      super.key,
      required this.label,
      required this.value,
      required this.icon
  });
  final String label,
  value;
  final IconData icon;
        @override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(
      14),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,
            children:[Icon(icon,
          color:KoterColors.purple),
          const SizedBox(height:9),
            Text(label,
              style:const TextStyle(fontSize:11,
          color:KoterColors.muted)),
          const SizedBox(height:5),
            FittedBox(fit:BoxFit.scaleDown,
            alignment:Alignment.centerLeft,
              child:Text(value,
                style:const TextStyle(fontSize:21,
  fontWeight:FontWeight.w900)))])));
}
class EmptyMessage extends StatelessWidget {
    const EmptyMessage(this.text,
    {
      super.key,
      this.icon=Icons.inbox_outlined
  });
  final String text;
  final IconData icon;
        @override Widget build(BuildContext context)=>Center(child:Padding(padding:const EdgeInsets.all(
      30),
        child:Column(mainAxisSize:MainAxisSize.min,
            children:[Icon(icon,
            color:KoterColors.purple,
          size:45),
          const SizedBox(height:12),
            Text(text,
            textAlign:TextAlign.center,
  style:const TextStyle(color:KoterColors.muted))])));
}
