import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const SoilSmartApp());

// DEMO: true permet de tester l'application sans backend.
// Quand FastAPI est prêt, passer à false et modifier apiBaseUrl.
const bool useMockData = true;
const String apiBaseUrl = 'http://10.0.2.2:8000'; // Android Emulator

const green = Color(0xFF246B4B);
const pale = Color(0xFFE8F1E9);
const ink = Color(0xFF203027);
const grey = Color(0xFF718078);

class SoilSmartApp extends StatelessWidget {
  const SoilSmartApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SoilSmart',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: green),
      scaffoldBackgroundColor: const Color(0xFFF6F8F5),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF6F8F5), foregroundColor: ink),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: green)),
      ),
    ),
    home: const AppShell(),
  );
}

class Reading {
  final double ph, ec;
  final DateTime date;
  const Reading(this.ph, this.ec, this.date);
  Map<String,dynamic> toJson() => {'ph':ph,'ec':ec,'date':date.toIso8601String()};
  factory Reading.fromJson(Map<String,dynamic> j) =>
      Reading((j['ph'] as num).toDouble(), (j['ec'] as num).toDouble(),
          DateTime.tryParse('${j['date']}') ?? DateTime.now());
}

class Crop {
  final String name, suitability, reason;
  const Crop(this.name,this.suitability,this.reason);
  Map<String,dynamic> toJson()=>{'name':name,'suitability':suitability,'reason':reason};
  factory Crop.fromJson(Map<String,dynamic> j)=>Crop(
      '${j['name'] ?? j['crop'] ?? 'Culture'}',
      '${j['suitability'] ?? 'À vérifier'}',
      '${j['reason'] ?? j['explanation'] ?? ''}');
}

class Report {
  final Reading reading;
  final String soil, nutrients, advice;
  final List<Crop> crops;
  final bool demo;
  const Report(this.reading,this.soil,this.nutrients,this.crops,this.advice,{this.demo=false});
  Map<String,dynamic> toJson()=> {
    'reading':reading.toJson(),'soil_condition':soil,'nutrient_status':nutrients,
    'crop_recommendations':crops.map((c)=>c.toJson()).toList(),
    'improvement_advice':advice,'demo':demo
  };
  factory Report.fromJson(Map<String,dynamic> j, Reading r) {
    final list=(j['crop_recommendations'] ?? j['crops'] ?? []) as List;
    return Report(r,'${j['soil_condition'] ?? ''}','${j['nutrient_status'] ?? ''}',
        list.whereType<Map>().map((e)=>Crop.fromJson(Map<String,dynamic>.from(e))).toList(),
        '${j['improvement_advice'] ?? j['advice'] ?? ''}');
  }
  factory Report.fromStored(Map<String,dynamic> j) {
    final r=Reading.fromJson(Map<String,dynamic>.from(j['reading']));
    final x=Report.fromJson(j,r);
    return Report(r,x.soil,x.nutrients,x.crops,x.advice,demo:j['demo']==true);
  }
}

class Api {
  static Future<Map<String,dynamic>?> latest() async {
    if(useMockData) {
      await Future.delayed(const Duration(milliseconds:300));
      return {'ph':6.8,'ec':1.2,'source':'demo'};
    }
    final r=await http.get(Uri.parse('$apiBaseUrl/api/soil/latest')).timeout(const Duration(seconds:10));
    if(r.statusCode!=200) throw Exception('Lecture capteur impossible (${r.statusCode})');
    return jsonDecode(r.body) as Map<String,dynamic>;
  }

  static Future<Report> analyse(Reading reading,String soilType,String crop,
      double? n,double? p,double? k) async {
    if(useMockData) {
      await Future.delayed(const Duration(milliseconds:600));
      final npk=(n==null && p==null && k==null)
          ? 'Résultats NPK non fournis : aucune carence ne peut être évaluée.'
          : 'Valeurs saisies — N: ${n ?? '—'}, P: ${p ?? '—'}, K: ${k ?? '—'}. Vérifier les unités et la méthode du kit.';
      return Report(reading,
          'pH : ${reading.ph}. EC : ${reading.ec} mS/cm. Type de sol déclaré : $soilType. Interprétation de démonstration à remplacer par les règles validées du backend.',
          npk,
          const [
            Crop('Olivier','À vérifier','Comparer pH, EC et texture avec les références validées.'),
            Crop('Orge','À vérifier','La tolérance dépend notamment de la variété et des conditions.'),
            Crop('Blé dur','À vérifier','Vérifier les besoins de la variété et le contexte local.'),
            Crop('Tomate','À vérifier','Vérifier notamment la salinité et le drainage.')
          ],
          'Culture souhaitée : $crop. Confirmer les mesures et les références agronomiques avant toute intervention.',
          demo:true);
    }
    final response=await http.post(Uri.parse('$apiBaseUrl/api/soil/analyze'),
        headers:{'Content-Type':'application/json'},
        body:jsonEncode({'ph':reading.ph,'ec':reading.ec,'soil_type':soilType,
          'selected_crop':crop,'npk':{'nitrogen':n,'phosphorus':p,'potassium':k}})
    ).timeout(const Duration(seconds:25));
    if(response.statusCode<200 || response.statusCode>=300) {
      throw Exception('Erreur backend (${response.statusCode})');
    }
    return Report.fromJson(jsonDecode(response.body),reading);
  }
}

class HistoryStore {
  static const key='soil_reports';
  static Future<List<Report>> load() async {
    final p=await SharedPreferences.getInstance();
    final raw=p.getStringList(key) ?? [];
    return raw.map((s) { try { return Report.fromStored(jsonDecode(s)); } catch(_){ return null; } })
        .whereType<Report>().toList();
  }
  static Future<void> save(Report r) async {
    final p=await SharedPreferences.getInstance();
    final old=await load();
    old.insert(0,r);
    await p.setStringList(key,old.take(30).map((x)=>jsonEncode(x.toJson())).toList());
  }
  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove(key);
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override State<AppShell> createState()=>_AppShellState();
}
class _AppShellState extends State<AppShell> {
  int tab=0, refresh=0;
  @override Widget build(BuildContext context) {
    final pages=[
      HomeScreen(onAnalyse:()=>setState(()=>tab=1),refresh:refresh),
      AnalysisScreen(onSaved:()=>setState(()=>refresh++)),
      HistoryScreen(refresh:refresh),
      const SettingsScreen()
    ];
    return Scaffold(
      body:IndexedStack(index:tab,children:pages),
      bottomNavigationBar:NavigationBar(selectedIndex:tab,
          onDestinationSelected:(i)=>setState(()=>tab=i),
          destinations:const [
            NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home),label:'Accueil'),
            NavigationDestination(icon:Icon(Icons.science_outlined),selectedIcon:Icon(Icons.science),label:'Analyse'),
            NavigationDestination(icon:Icon(Icons.history),label:'Historique'),
            NavigationDestination(icon:Icon(Icons.settings_outlined),selectedIcon:Icon(Icons.settings),label:'Paramètres')
          ]),
    );
  }
}

class HomeScreen extends StatelessWidget {
  final VoidCallback onAnalyse; final int refresh;
  const HomeScreen({super.key,required this.onAnalyse,required this.refresh});
  @override Widget build(BuildContext context)=>SafeArea(
      child:FutureBuilder<List<Report>>(key:ValueKey(refresh),future:HistoryStore.load(),builder:(c,s){
        final reports=s.data ?? [];
        return ListView(padding:const EdgeInsets.all(20),children:[
          Row(children:[
            Container(width:48,height:48,decoration:BoxDecoration(color:pale,borderRadius:BorderRadius.circular(15)),
                child:const Icon(Icons.eco,color:green,size:28)),
            const SizedBox(width:12),
            const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('SoilSmart',style:TextStyle(fontSize:23,fontWeight:FontWeight.bold,color:ink)),
              Text('Analyse intelligente du sol',style:TextStyle(color:grey,fontSize:12))
            ])
          ]),
          const SizedBox(height:28),
          Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(
              borderRadius:BorderRadius.circular(22),
              gradient:const LinearGradient(colors:[green,Color(0xFF478C68)])),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                const Text('Votre sol, mieux compris.',style:TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.bold)),
                const SizedBox(height:9),
                const Text('Mesurez le pH et la conductivité, puis consultez une analyse simple.',style:TextStyle(color:Colors.white70,height:1.4)),
                const SizedBox(height:18),
                FilledButton(onPressed:onAnalyse,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:green),
                    child:const Text('Nouvelle analyse'))
              ])),
          const SizedBox(height:24),
          const Text('Vue d’ensemble',style:TextStyle(color:ink,fontSize:18,fontWeight:FontWeight.bold)),
          const SizedBox(height:12),
          Row(children:[
            Expanded(child:StatCard('Analyses','${reports.length}',Icons.analytics_outlined)),
            const SizedBox(width:12),
            Expanded(child:StatCard('Dernier pH',reports.isEmpty?'—':reports.first.reading.ph.toStringAsFixed(1),Icons.science_outlined))
          ]),
          const SizedBox(height:24),
          const Text('Fonctionnalités',style:TextStyle(color:ink,fontSize:18,fontWeight:FontWeight.bold)),
          const SizedBox(height:10),
          const Feature(Icons.science_outlined,'État du sol','Interprétation du pH et de l’EC.'),
          const Feature(Icons.bubble_chart_outlined,'État nutritionnel','NPK si les résultats sont disponibles.'),
          const Feature(Icons.grass_outlined,'Cultures recommandées','Comparaison avec une petite base de références.'),
          const Feature(Icons.tips_and_updates_outlined,'Conseils','Explications et pistes d’amélioration.'),
          const SizedBox(height:15),
          const Text('Les résultats sont indicatifs et ne remplacent pas une analyse de laboratoire.',
              style:TextStyle(color:grey,fontSize:12))
        ]);
      })
  );
}

class AnalysisScreen extends StatefulWidget {
  final VoidCallback onSaved;
  const AnalysisScreen({super.key,required this.onSaved});
  @override State<AnalysisScreen> createState()=>_AnalysisScreenState();
}
class _AnalysisScreenState extends State<AnalysisScreen> {
  final form=GlobalKey<FormState>();
  final ph=TextEditingController(text:'6.8'), ec=TextEditingController(text:'1.2');
  final n=TextEditingController(), p=TextEditingController(), k=TextEditingController();
  String soil='Limoneux', crop='Aucune préférence';
  bool busy=false, sensorBusy=false; String? sensorInfo;
  @override void dispose(){ph.dispose();ec.dispose();n.dispose();p.dispose();k.dispose();super.dispose();}
  double? optional(String s)=>s.trim().isEmpty?null:double.tryParse(s.replaceAll(',','.'));
  String? validate(String? s,double min,double max){
    if(s==null||s.trim().isEmpty)return 'Obligatoire';
    final v=double.tryParse(s.replaceAll(',','.'));
    if(v==null)return 'Nombre invalide';
    if(v<min||v>max)return 'Valeur entre $min et $max';
    return null;
  }
  Future<void> readSensor() async {
    setState(()=>sensorBusy=true);
    try{
      final data=await Api.latest();
      if(data!=null){ph.text='${data['ph']}';ec.text='${data['ec']}';}
      setState(()=>sensorInfo=useMockData?'Valeurs de démonstration chargées.':'Mesures reçues du backend.');
    }catch(e){setState(()=>sensorInfo='Capteur indisponible : $e');}
    finally{if(mounted)setState(()=>sensorBusy=false);}
  }
  Future<void> submit() async {
    if(!form.currentState!.validate())return;
    setState(()=>busy=true);
    try{
      final reading=Reading(double.parse(ph.text.replaceAll(',','.')),
          double.parse(ec.text.replaceAll(',','.')),DateTime.now());
      final result=await Api.analyse(reading,soil,crop,optional(n.text),optional(p.text),optional(k.text));
      await HistoryStore.save(result); widget.onSaved();
      if(mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>ReportScreen(report:result)));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Analyse impossible : $e')));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>SafeArea(child:Form(key:form,child:ListView(padding:const EdgeInsets.all(20),children:[
    const Text('Nouvelle analyse',style:TextStyle(color:ink,fontSize:25,fontWeight:FontWeight.bold)),
    const SizedBox(height:5),const Text('Saisissez les mesures de votre échantillon.',style:TextStyle(color:grey)),
    const SizedBox(height:22),
    Row(children:[const Expanded(child:Text('Mesures du sol',style:TextStyle(color:ink,fontSize:17,fontWeight:FontWeight.bold))),
      TextButton.icon(onPressed:sensorBusy?null:readSensor,icon: sensorBusy?const SizedBox(width:15,height:15,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.sensors),label:const Text('Lire capteur'))]),
    if(sensorInfo!=null)Text(sensorInfo!,style:const TextStyle(color:grey,fontSize:12)),
    const SizedBox(height:10),
    Row(children:[
      Expanded(child:NumField(ph,'pH','0 à 14',(v)=>validate(v,0,14))),
      const SizedBox(width:12),
      Expanded(child:NumField(ec,'EC (mS/cm)','Conductivité',(v)=>validate(v,0,100)))
    ]),
    const SizedBox(height:22),
    const Text('Informations complémentaires',style:TextStyle(color:ink,fontSize:17,fontWeight:FontWeight.bold)),
    const SizedBox(height:10),
    DropdownButtonFormField<String>(value:soil,decoration:const InputDecoration(labelText:'Type de sol'),
        items:['Sableux','Limoneux','Argileux','Inconnu'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),
        onChanged:(v)=>setState(()=>soil=v??soil)),
    const SizedBox(height:12),
    DropdownButtonFormField<String>(value:crop,decoration:const InputDecoration(labelText:'Culture souhaitée'),
        items:['Aucune préférence','Blé dur','Orge','Olivier','Palmier dattier','Tomate','Oranger','Citronnier','Mandarinier']
            .map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),
        onChanged:(v)=>setState(()=>crop=v??crop)),
    const SizedBox(height:22),
    const Text('Résultats NPK (facultatifs)',style:TextStyle(color:ink,fontSize:17,fontWeight:FontWeight.bold)),
    const SizedBox(height:5),
    const Text('Entrez les valeurs de votre kit ou analyse et vérifiez les unités utilisées.',style:TextStyle(color:grey,fontSize:12)),
    const SizedBox(height:10),
    Row(children:[
      Expanded(child:NumField(n,'Azote N','Optionnel',null)),
      const SizedBox(width:8),
      Expanded(child:NumField(p,'Phosphore P','Optionnel',null)),
      const SizedBox(width:8),
      Expanded(child:NumField(k,'Potassium K','Optionnel',null))
    ]),
    const SizedBox(height:24),
    FilledButton.icon(onPressed:busy?null:submit,
        icon:busy?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.auto_awesome),
        label:Text(busy?'Analyse en cours…':'Analyser mon sol'),
        style:FilledButton.styleFrom(backgroundColor:green,minimumSize:const Size.fromHeight(54))),
    const SizedBox(height:10),
    const Text('Les valeurs préremplies sont des exemples de démonstration. Vérifiez-les avant l’analyse.',style:TextStyle(color:grey,fontSize:11))
  ])));
}

class ReportScreen extends StatelessWidget {
  final Report report;
  const ReportScreen({super.key,required this.report});
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Rapport du sol')),
      body:ListView(padding:const EdgeInsets.all(20),children:[
        if(report.demo)Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFFFFF2D9),borderRadius:BorderRadius.circular(12)),
            child:const Text('MODE DÉMONSTRATION — résultats fictifs, à remplacer par les résultats du backend.',style:TextStyle(color:Color(0xFF805A18),fontSize:12))),
        const SizedBox(height:12),
        Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:pale,borderRadius:BorderRadius.circular(16)),
            child:Text('pH ${report.reading.ph.toStringAsFixed(2)}   •   EC ${report.reading.ec.toStringAsFixed(2)} mS/cm',
                style:const TextStyle(color:green,fontWeight:FontWeight.bold))),
        const SizedBox(height:15),
        ReportPanel('1. État du sol',report.soil,Icons.science_outlined),
        ReportPanel('2. État nutritionnel',report.nutrients,Icons.bubble_chart_outlined),
        const Text('3. Cultures recommandées',style:TextStyle(color:ink,fontSize:18,fontWeight:FontWeight.bold)),
        const SizedBox(height:10),
        if(report.crops.isEmpty)const Text('Aucune recommandation disponible.')
        else ...report.crops.map((c)=>CropTile(c)),
        const SizedBox(height:12),
        ReportPanel('4. Conseils d’amélioration',report.advice,Icons.tips_and_updates_outlined)
      ]));
}

class HistoryScreen extends StatefulWidget {
  final int refresh;
  const HistoryScreen({super.key,required this.refresh});
  @override State<HistoryScreen> createState()=>_HistoryScreenState();
}
class _HistoryScreenState extends State<HistoryScreen>{
  late Future<List<Report>> future;
  @override void initState(){super.initState();future=HistoryStore.load();}
  @override void didUpdateWidget(covariant HistoryScreen old){super.didUpdateWidget(old);if(old.refresh!=widget.refresh)future=HistoryStore.load();}
  Future<void> clear()async{await HistoryStore.clear();setState(()=>future=HistoryStore.load());}
  @override Widget build(BuildContext context)=>SafeArea(child:FutureBuilder<List<Report>>(future:future,builder:(c,s){
    final items=s.data??[];
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(20,20,20,10),child:Row(children:[
        const Expanded(child:Text('Historique',style:TextStyle(color:ink,fontSize:25,fontWeight:FontWeight.bold))),
        if(items.isNotEmpty)TextButton(onPressed:clear,child:const Text('Effacer'))
      ])),
      Expanded(child:s.connectionState!=ConnectionState.done?const Center(child:CircularProgressIndicator()):
      items.isEmpty?const Center(child:Text('Aucune analyse enregistrée.',style:TextStyle(color:grey))):
      ListView.separated(padding:const EdgeInsets.all(16),itemCount:items.length,
          separatorBuilder:(_,__)=>const SizedBox(height:8),
          itemBuilder:(c,i){final r=items[i];return Card(child:ListTile(
              leading:const CircleAvatar(backgroundColor:pale,child:Icon(Icons.grass,color:green)),
              title:Text('pH ${r.reading.ph.toStringAsFixed(1)} • EC ${r.reading.ec.toStringAsFixed(1)}'),
              subtitle:Text('${r.reading.date.day}/${r.reading.date.month}/${r.reading.date.year}'),
              trailing:const Icon(Icons.chevron_right),
              onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ReportScreen(report:r)))
          ));}))
    ]);
  }));
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override Widget build(BuildContext context)=>SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
    const Text('Paramètres',style:TextStyle(color:ink,fontSize:25,fontWeight:FontWeight.bold)),
    const SizedBox(height:18),
    const Feature(Icons.device_hub_outlined,'Connexion','ESP32 → MQTT → Raspberry Pi → FastAPI'),
    const Feature(Icons.cloud_outlined,'Service IA','L’API IA est appelée par le backend, jamais directement depuis Flutter.'),
    const Feature(Icons.storage_outlined,'Historique','Les 30 derniers rapports sont enregistrés localement.'),
    const SizedBox(height:15),
    const Text('SoilSmart — mini-projet académique IoT. Les résultats sont indicatifs.',style:TextStyle(color:grey,fontSize:12))
  ]));
}

class NumField extends StatelessWidget {
  final TextEditingController controller; final String label,hint;
  final String? Function(String?)? validator;
  const NumField(this.controller,this.label,this.hint,this.validator,{super.key});
  @override Widget build(BuildContext context)=>TextFormField(controller:controller,
      keyboardType:const TextInputType.numberWithOptions(decimal:true),
      validator:validator,decoration:InputDecoration(labelText:label,hintText:hint));
}
class Feature extends StatelessWidget {
  final IconData icon;final String title,subtitle;
  const Feature(this.icon,this.title,this.subtitle,{super.key});
  @override Widget build(BuildContext context)=>Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(14),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(15)),
      child:Row(children:[
        Container(width:42,height:42,decoration:BoxDecoration(color:pale,borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:green)),
        const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(title,style:const TextStyle(color:ink,fontWeight:FontWeight.bold)),
          const SizedBox(height:3),Text(subtitle,style:const TextStyle(color:grey,fontSize:12))
        ]))
      ]));
}
class StatCard extends StatelessWidget {
  final String label,value;final IconData icon;
  const StatCard(this.label,this.value,this.icon,{super.key});
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(15),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(icon,color:green),const SizedBox(height:12),
        Text(value,style:const TextStyle(color:ink,fontSize:24,fontWeight:FontWeight.bold)),
        Text(label,style:const TextStyle(color:grey,fontSize:12))
      ]));
}
class ReportPanel extends StatelessWidget {
  final String title,content;final IconData icon;
  const ReportPanel(this.title,this.content,this.icon,{super.key});
  @override Widget build(BuildContext context)=>Container(margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Icon(icon,color:green),const SizedBox(width:9),Text(title,style:const TextStyle(color:ink,fontWeight:FontWeight.bold))]),
        const SizedBox(height:10),Text(content,style:const TextStyle(color:grey,height:1.45))
      ]));
}
class CropTile extends StatelessWidget {
  final Crop crop;const CropTile(this.crop,{super.key});
  @override Widget build(BuildContext context)=>Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(14),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Expanded(child:Text(crop.name,style:const TextStyle(color:ink,fontWeight:FontWeight.bold))),
          Text(crop.suitability,style:const TextStyle(color:green,fontSize:12,fontWeight:FontWeight.bold))]),
        if(crop.reason.isNotEmpty)Padding(padding:const EdgeInsets.only(top:7),child:Text(crop.reason,style:const TextStyle(color:grey,fontSize:12)))
      ]));
}
