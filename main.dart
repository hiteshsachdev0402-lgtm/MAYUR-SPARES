import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() => runApp(const MayurSparesApp());

class Product {
  String id, name, category, code, description, imagePath;
  double price;
  Product({required this.id, required this.name, required this.category,
    required this.code, required this.description, required this.price,
    required this.imagePath});
  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'category': category, 'code': code,
    'description': description, 'price': price, 'imagePath': imagePath
  };
  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: j['id'] ?? '', name: j['name'] ?? '', category: j['category'] ?? 'Other',
    code: j['code'] ?? '', description: j['description'] ?? '',
    price: (j['price'] as num?)?.toDouble() ?? 0,
    imagePath: j['imagePath'] ?? '');
}

class MayurSparesApp extends StatelessWidget {
  const MayurSparesApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MAYUR SPARES',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff123b67)),
      useMaterial3: true, scaffoldBackgroundColor: const Color(0xfff5f7fa)),
    home: const CataloguePage());
}

class CataloguePage extends StatefulWidget {
  const CataloguePage({super.key});
  @override
  State<CataloguePage> createState() => _CataloguePageState();
}

class _CataloguePageState extends State<CataloguePage> {
  List<Product> products = [];
  Set<String> selected = {};
  String category = 'All';
  String query = '';
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('products') ?? '[]';
    products = (jsonDecode(raw) as List).map((e) => Product.fromJson(e)).toList();
    if (products.isEmpty) {
      products = [
        Product(id:'demo1', name:'Washing Machine Inlet Pipe', category:'Washing Machine',
          code:'WM-IP-3M', description:'3 metre inlet pipe', price:85, imagePath:''),
        Product(id:'demo2', name:'Refrigerator Condenser', category:'Refrigeration',
          code:'RF-C-8U', description:'8U condenser', price:240, imagePath:''),
        Product(id:'demo3', name:'Mixer Grinder Motor', category:'Mixer',
          code:'MX-M-01', description:'Heavy duty motor', price:650, imagePath:''),
      ];
      await _save();
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('products', jsonEncode(products.map((e) => e.toJson()).toList()));
  }

  List<String> get categories => ['All', ...{...products.map((p) => p.category)}.toList()..sort()];
  List<Product> get filtered => products.where((p) =>
    (category == 'All' || p.category == category) &&
    ('${p.name} ${p.code} ${p.description}'.toLowerCase().contains(query.toLowerCase()))
  ).toList();

  Future<void> _admin() async {
    final pin = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Admin login'),
      content: TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Admin PIN')),
      actions: [
        TextButton(onPressed:()=>Navigator.pop(c,false), child: const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(c,pin.text=='1234'), child: const Text('Login'))
      ]));
    if (ok == true && mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => AdminPage(
        products: products, onChanged: (updated) async {
          setState(() { products = updated; selected.removeWhere((id)=>!products.any((p)=>p.id==id)); });
          await _save();
        })));
      setState(() {});
    } else if (ok == false && mounted && pin.text.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Incorrect PIN')));
    }
  }

  Future<void> _shareSelected() async {
    final chosen = products.where((p)=>selected.contains(p.id)).toList();
    if (chosen.isEmpty) return;
    final files = chosen.where((p)=>p.imagePath.isNotEmpty && File(p.imagePath).existsSync())
      .map((p)=>XFile(p.imagePath)).toList();
    final message = chosen.map((p) =>
      '${p.name}\nCode: ${p.code}\nPrice: ₹${p.price.toStringAsFixed(2)}\n${p.description}'
    ).join('\n\n----------------\n\n');
    await Share.shareXFiles(files, text: 'MAYUR SPARES\n\n$message',
      subject: 'MAYUR SPARES Product Catalogue');
  }

  Future<void> _sharePdf() async {
    final chosen = products.where((p)=>selected.contains(p.id)).toList();
    if (chosen.isEmpty) return;
    final doc = pw.Document();
    final rows = <pw.Widget>[];
    for (final p in chosen) {
      pw.Widget? img;
      if (p.imagePath.isNotEmpty && File(p.imagePath).existsSync()) {
        img = pw.Image(pw.MemoryImage(await File(p.imagePath).readAsBytes()), width: 85, height: 75, fit: pw.BoxFit.contain);
      }
      rows.add(pw.Container(margin: const pw.EdgeInsets.only(bottom: 12), padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400)),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          if (img != null) img else pw.Container(width:85,height:75,child:pw.Center(child:pw.Text('MAYUR'))),
          pw.SizedBox(width:12),
          pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(p.name, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.Text('Code: ${p.code}'),
            pw.Text('Category: ${p.category}'),
            pw.Text(p.description),
            pw.Text('Price: Rs. ${p.price.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))
          ]))
        ])));
    }
    doc.addPage(pw.MultiPage(pageFormat: PdfPageFormat.a4, build: (_) => [
      pw.Header(level:0, child:pw.Text('MAYUR SPARES', style:pw.TextStyle(fontSize:24,fontWeight:pw.FontWeight.bold))),
      pw.Text('Product Catalogue', style: const pw.TextStyle(fontSize:16)),
      pw.SizedBox(height:16), ...rows,
      pw.SizedBox(height:12), pw.Text('Prices are subject to confirmation.')
    ]));
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/mayur_spares_catalogue.pdf');
    await file.writeAsBytes(await doc.save());
    await Share.shareXFiles([XFile(file.path)], text:'MAYUR SPARES Product Catalogue');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xff123b67), foregroundColor: Colors.white,
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('MAYUR SPARES', style: TextStyle(fontWeight:FontWeight.bold, letterSpacing:1)),
          Text('Wholesale Product Catalogue', style:TextStyle(fontSize:11))
        ]),
        actions: [IconButton(tooltip:'Admin panel', onPressed:_admin, icon:const Icon(Icons.admin_panel_settings))]),
      body: loading ? const Center(child:CircularProgressIndicator()) : Column(children: [
        Padding(padding:const EdgeInsets.fromLTRB(12,12,12,6), child:TextField(
          onChanged:(v)=>setState(()=>query=v), decoration:InputDecoration(
            hintText:'Search products or product code', prefixIcon:const Icon(Icons.search),
            filled:true, fillColor:Colors.white, border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none)))),
        SizedBox(height:48, child:ListView(scrollDirection:Axis.horizontal, padding:const EdgeInsets.symmetric(horizontal:8),
          children:categories.map((c)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4), child:ChoiceChip(
            label:Text(c), selected:category==c, onSelected:(_)=>setState(()=>category=c)))).toList())),
        Expanded(child:filtered.isEmpty ? const Center(child:Text('No products found. Add products from Admin.')) :
          GridView.builder(padding:const EdgeInsets.all(10), gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount:2, childAspectRatio:.72, crossAxisSpacing:10, mainAxisSpacing:10),
            itemCount:filtered.length, itemBuilder:(context,i) {
              final p=filtered[i]; final isSelected=selected.contains(p.id);
              return InkWell(onTap:()=>setState(()=>isSelected?selected.remove(p.id):selected.add(p.id)),
                child:Card(clipBehavior:Clip.antiAlias, elevation:1, child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
                  Expanded(child:Stack(fit:StackFit.expand, children:[
                    Container(color:Colors.white, child:p.imagePath.isNotEmpty && File(p.imagePath).existsSync()
                      ? Image.file(File(p.imagePath),fit:BoxFit.contain)
                      : const Center(child:Icon(Icons.inventory_2_outlined,size:58,color:Color(0xff9aa8b8)))),
                    Positioned(right:6,top:6,child:Checkbox(value:isSelected,onChanged:(_)=>setState(()=>isSelected?selected.remove(p.id):selected.add(p.id))))
                  ])),
                  Padding(padding:const EdgeInsets.fromLTRB(10,4,10,10), child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
                    Text(p.name,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w600)),
                    Text(p.code,style:const TextStyle(fontSize:11,color:Colors.grey)),
                    Text('₹${p.price.toStringAsFixed(2)}',style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:Color(0xff123b67))),
                    Text(p.category,style:const TextStyle(fontSize:11,color:Colors.grey))
                  ]))
                ])));
            })),
        if(selected.isNotEmpty) Container(color:Colors.white,padding:const EdgeInsets.all(10),child:Row(children:[
          Expanded(child:Text('${selected.length} product(s) selected',style:const TextStyle(fontWeight:FontWeight.w600))),
          OutlinedButton.icon(onPressed:_sharePdf,icon:const Icon(Icons.picture_as_pdf),label:const Text('PDF')),
          const SizedBox(width:8),
          FilledButton.icon(onPressed:_shareSelected,icon:const Icon(Icons.share),label:const Text('Share'))
        ]))
      ]),
      floatingActionButton: FloatingActionButton.extended(onPressed:_admin, icon:const Icon(Icons.add), label:const Text('Add Product')),
    );
  }
}

class AdminPage extends StatefulWidget {
  final List<Product> products;
  final ValueChanged<List<Product>> onChanged;
  const AdminPage({super.key,required this.products,required this.onChanged});
  @override
  State<AdminPage> createState()=>_AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  late List<Product> items;
  @override
  void initState(){super.initState();items=List.from(widget.products);}
  Future<String> _copyImage(XFile x) async {
    final dir=await getApplicationDocumentsDirectory();
    final folder=Directory('${dir.path}/product_images');
    if(!await folder.exists()) await folder.create(recursive:true);
    final ext=x.path.contains('.')?x.path.split('.').last:'jpg';
    final target='${folder.path}/${DateTime.now().microsecondsSinceEpoch}.$ext';
    return (await File(x.path).copy(target)).path;
  }
  Future<void> _edit([Product? old]) async {
    final name=TextEditingController(text:old?.name??'');
    final code=TextEditingController(text:old?.code??'');
    final cat=TextEditingController(text:old?.category??'');
    final desc=TextEditingController(text:old?.description??'');
    final price=TextEditingController(text:old?.price.toString()??'');
    String image=old?.imagePath??'';
    final picker=ImagePicker();
    final result=await showDialog<Product>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
      title:Text(old==null?'Add product':'Edit product'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        if(image.isNotEmpty && File(image).existsSync()) Image.file(File(image),height:100),
        OutlinedButton.icon(onPressed:()async{
          final x=await picker.pickImage(source:ImageSource.gallery,imageQuality:85);
          if(x!=null){image=await _copyImage(x);setD((){});}
        },icon:const Icon(Icons.photo_library),label:const Text('Choose product image')),
        TextField(controller:name,decoration:const InputDecoration(labelText:'Product name')),
        TextField(controller:code,decoration:const InputDecoration(labelText:'Product code / model')),
        TextField(controller:cat,decoration:const InputDecoration(labelText:'Category')),
        TextField(controller:price,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Wholesale price (₹)')),
        TextField(controller:desc,maxLines:2,decoration:const InputDecoration(labelText:'Description / specifications')),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:(){
          final n=name.text.trim(); final v=double.tryParse(price.text.trim());
          if(n.isEmpty || v==null || v<0){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter a product name and valid price')));return;}
          Navigator.pop(ctx,Product(id:old?.id??DateTime.now().microsecondsSinceEpoch.toString(),
            name:n,code:code.text.trim(),category:cat.text.trim().isEmpty?'Other':cat.text.trim(),
            description:desc.text.trim(),price:v,imagePath:image));
        },child:const Text('Save'))
      ])));
    if(result!=null){setState((){
      final idx=items.indexWhere((p)=>p.id==result.id);
      if(idx<0)items.add(result);else items[idx]=result;
    });widget.onChanged(items);}
  }
  void _delete(Product p){setState(()=>items.removeWhere((x)=>x.id==p.id));widget.onChanged(items);}
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Admin – Manage Products')),
    floatingActionButton:FloatingActionButton.extended(onPressed:()=>_edit(),icon:const Icon(Icons.add),label:const Text('Add product')),
    body:items.isEmpty?const Center(child:Text('No products yet')):ListView.builder(itemCount:items.length,itemBuilder:(c,i){
      final p=items[i];return ListTile(
        leading: p.imagePath.isNotEmpty&&File(p.imagePath).existsSync()?Image.file(File(p.imagePath),width:54,height:54,fit:BoxFit.cover):const CircleAvatar(child:Icon(Icons.inventory)),
        title:Text(p.name),subtitle:Text('${p.category} • ${p.code} • ₹${p.price.toStringAsFixed(2)}'),
        onTap:()=>_edit(p),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>_delete(p)));
    }));
}
