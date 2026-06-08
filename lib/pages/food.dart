import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api.dart';
import '../services/app_state.dart';
import '../services/expiry_service.dart';

const _fcats = ['蔬菜','水果','肉类','海鲜','蛋奶','豆制品','主食','调料','零食','饮品','其他'];
const _funits = ['个','克','斤','把','盒','瓶','袋','根','颗','升'];

class FoodPage extends StatefulWidget { const FoodPage({super.key}); @override State<FoodPage> createState() => _FoodPageState(); }

class _FoodPageState extends State<FoodPage> {
  List<dynamic> _items = [], _filtered = []; bool _loading = true; String _search = '', _activeCat = '全部';
  String? _editId, _fName, _fCat = '其他', _fUnit = '个', _fNote; double? _fQty;
  final _form = GlobalKey<FormState>(); bool _cl = false; dynamic _cr;
  final _expiryCtrl = TextEditingController();
  int _expiryDays = 3;

  @override void initState() { super.initState(); _load(); _loadExpiryDays(); }
  Future<void> _loadExpiryDays() async {
    final d = await ExpiryService.getDays();
    if (mounted) setState(() => _expiryDays = d);
  }

  Future<void> _load() async {
    try { final i = await ApiClient.getIngredients(type: 'food', category: _activeCat); setState(() { _items = i; _filtered = i; _loading = false; }); }
    catch (_) { setState(() => _loading = false); }
  }
  void _filt() { final q = _search.toLowerCase(); setState(() => _filtered = q.isEmpty ? _items : _items.where((i) => '${i['name']}'.toLowerCase().contains(q)).toList()); }
  String _exp(String d) { final n = DateTime.parse(d).difference(DateTime.now()).inDays; if (n<0) return '已过期 ${-n}天'; if (n==0) return '今天过期'; if (n<=_expiryDays) return '$n天后过期'; return '剩 $n 天'; }
  Color _ec(String d) { final n = DateTime.parse(d).difference(DateTime.now()).inDays; if (n<0) return Colors.red; if (n<=_expiryDays) return Colors.orange; return Colors.green; }

  void _openForm([dynamic item]) {
    _editId = item?['id']; _fName = item?['name']??''; _fQty = (item?['quantity']??1).toDouble(); _fUnit = item?['unit']??'个'; _fCat = item?['category']??'其他';
    final exp = item?['expiryDate']?.toString().substring(0,10)??'';
    _expiryCtrl.text = exp; _fNote = item?['notes']??'';
    showModalBottomSheet(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _bf()).then((_) => setState(() {}));
  }

  Future<void> _sv() async {
    if (!_form.currentState!.validate()) return; _form.currentState!.save();
    final d = <String,dynamic>{'name':_fName,'type':'food','quantity':_fQty,'unit':_fUnit,'category':_fCat,'expiryDate':_expiryCtrl.text,'notes':_fNote?.isNotEmpty==true?_fNote:null};
    try { if (_editId!=null) await ApiClient.updateIngredient(_editId!,d); else await ApiClient.createIngredient(d); inventoryNotifier.notify(); if(mounted) Navigator.pop(context); _load(); }
    catch(e){ if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e'))); }
  }

  Future<void> _del(String id) async { final ok = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('确定删除？'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('取消')),TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('删除',style:TextStyle(color:Colors.red)))])); if(ok==true){await ApiClient.deleteIngredient(id); inventoryNotifier.notify(); _load();} }

  Future<void> _cc() async { setState(()=>_cl=true); try{_cr=await ApiClient.checkConflict('food');}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));} setState(()=>_cl=false); if(mounted) showDialog(context:context,builder:(_)=>_cd()); }

  Widget _bf() {
    final bctx = context;
    return StatefulBuilder(builder: (ctx, sm) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(bctx).viewInsets.bottom),
        child: Form(key: _form, autovalidateMode: AutovalidateMode.onUserInteraction, child: ListView(
          shrinkWrap: true, padding: const EdgeInsets.all(20),
          children: [
            Text(_editId!=null?'编辑食物':'添加食物', style: Theme.of(ctx).textTheme.titleLarge), const SizedBox(height:16),
            TextFormField(initialValue:_fName, maxLength:10, decoration:const InputDecoration(labelText:'名称',border:OutlineInputBorder(),counterText:''), validator:(v)=>v == null || v.isEmpty?'不能为空':null, onSaved:(v)=>_fName=v), const SizedBox(height:12),
            Row(children:[
              Expanded(flex:2, child:TextFormField(initialValue:_fQty?.toString()??'', decoration:const InputDecoration(labelText:'数量',border:OutlineInputBorder()), keyboardType:TextInputType.numberWithOptions(decimal:true), inputFormatters:[FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))], validator:(v)=>v == null || v.isEmpty?'必填':null, onSaved:(v)=>_fQty=double.tryParse(v??'0')??0)),
              const SizedBox(width:8),
              Expanded(child:DropdownButtonFormField<String>(value:_fUnit, items:_funits.map((u)=>DropdownMenuItem(value:u,child:Text(u))).toList(), onChanged:(v)=>sm(()=>_fUnit=v!), decoration:const InputDecoration(labelText:'单位',border:OutlineInputBorder()))),
            ]), const SizedBox(height:12),
            DropdownButtonFormField<String>(value:_fCat, items:_fcats.map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(), onChanged:(v)=>sm(()=>_fCat=v!), decoration:const InputDecoration(labelText:'分类',border:OutlineInputBorder())), const SizedBox(height:12),
            TextFormField(
              controller: _expiryCtrl,
              readOnly: true,
              decoration: const InputDecoration(labelText:'过期日期 *', border:OutlineInputBorder(), suffixIcon:Icon(Icons.calendar_today)),
              validator: (v) => (v == null || v.isEmpty) ? '请选择日期' : null,
              onTap: () async {
                final d = await showDatePicker(context: ctx, initialDate: DateTime.now().add(const Duration(days: 1)),
                  firstDate: DateTime(2020), lastDate: DateTime(2100), locale: const Locale('zh'));
                if (d != null) _expiryCtrl.text = '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
              },
            ), const SizedBox(height:12),
            TextFormField(initialValue:_fNote, decoration:const InputDecoration(labelText:'备注（选填）',border:OutlineInputBorder()), maxLines:2, onSaved:(v)=>_fNote=v), const SizedBox(height:20),
            FilledButton(onPressed:_sv, child:const Text('保存')), const SizedBox(height:40),
          ]
        )),
      );
    });
  }

  Widget _cd() {
    if(_cl) return const AlertDialog(title:Text('食物相克分析'),content:Center(child:CircularProgressIndicator()));
    if(_cr==null) return const SizedBox();
    final cs=_cr['conflicts'] as List? ?? []; final s=_cr['summary']??''; final dis=_cr['disclaimer']??'';
    return AlertDialog(title:const Text('食物相克分析'),content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
      Text('分析 ${(_cr['items'] as List?)?.join('、') ?? ''}', style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:13)), const SizedBox(height:12),
      if(cs.isEmpty) Text('✅ $s',style:const TextStyle(color:Colors.green,fontWeight:FontWeight.w500)) else ...cs.map((c){
        final sev=c['severity']??''; final clr=sev=='严重'?Colors.red:sev=='注意'?Colors.orange:Colors.blue;
        return Card(color:clr.withOpacity(0.05),margin:const EdgeInsets.only(bottom:8),child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Chip(label:Text(sev,style:TextStyle(color:clr,fontSize:12)),backgroundColor:clr.withOpacity(0.1),padding:EdgeInsets.zero,materialTapTargetSize:MaterialTapTargetSize.shrinkWrap),const SizedBox(width:8),Text((c['items'] as List).join(' + '),style:const TextStyle(fontWeight:FontWeight.w500))]),
          const SizedBox(height:4), Text('${c['reason']}',style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:13)),
        ])));
      }),
      const Divider(), Text('⚠️ $dis',style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:12)),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('关闭'))]);
  }

  @override void dispose() { _expiryCtrl.dispose(); super.dispose(); }

  @override Widget build(BuildContext ctx) => Scaffold(appBar:AppBar(title:const Text('食物管理'),centerTitle:false),body:Column(children:[
    Padding(padding:const EdgeInsets.fromLTRB(12,8,12,0),child:Row(children:[Expanded(child:TextField(controller:TextEditingController(text:_search),decoration:InputDecoration(hintText:'搜索食物...',prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(icon:const Icon(Icons.search,color:Colors.blue),onPressed:_filt),border:const OutlineInputBorder(),isDense:true,contentPadding:const EdgeInsets.symmetric(vertical:10)),onSubmitted:(v){_search=v;_filt();},onChanged:(v){_search=v;if(v.isEmpty)_filt();})),const SizedBox(width:8),FilledButton.icon(onPressed:()=>_openForm(),icon:const Icon(Icons.add,size:20),label:const Text('添加'))])),
    if(_items.length>=2)
      Padding(
        padding: const EdgeInsets.symmetric(horizontal:12,vertical:4),
        child: SizedBox(width:double.infinity,
          child: FilledButton.tonalIcon(
            onPressed:_cc,
            icon: const Icon(Icons.warning_amber_rounded,size:18),
            label: const Text('食物相克分析'),
          ),
        ),
      ),
    SizedBox(height:48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal:12,vertical:8),
        children: ['全部',..._fcats].map((c)=>Padding(
          padding: const EdgeInsets.only(right:8),
          child: FilterChip(label:Text(c), selected:_activeCat==c, onSelected:(_){_activeCat=c;_load();}),
        )).toList(),
      ),
    ),
    Expanded(child: _loading
      ? const Center(child: CircularProgressIndicator())
      : _filtered.isEmpty
        ? Center(child: Text(_items.isEmpty?'还没有食物':'没有找到"$_search"',
            style: TextStyle(color: Theme.of(ctx).colorScheme.onSurfaceVariant)))
        : RefreshIndicator(onRefresh:_load,
            child: ListView.builder(padding: const EdgeInsets.all(12),
              itemCount: _filtered.length,
              itemBuilder: (_,i){
                final item = _filtered[i];
                final exp = _exp(item['expiryDate']);
                return Card(child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _ec(item['expiryDate']).withOpacity(0.1),
                    child: Icon(Icons.restaurant, color: _ec(item['expiryDate'])),
                  ),
                  title: Text('${item['name']}'),
                  subtitle: Text('${item['quantity']}${item['unit']} · ${item['category']}\n$exp'),
                  trailing: IconButton(icon: const Icon(Icons.delete_outline,color:Colors.red), onPressed:()=>_del(item['id'])),
                  onTap: ()=>_openForm(item),
                ));
              },
            ),
          ),
    ),
  ]));
}
