/// The recordings of MP3Quran.net in the reading of Hafs from Asim, the one the app's mushaf is in; those
/// of a reciter Quran Foundation already has, reciting the same way, are left out.
///
/// Checked on 2026-12-26: every sura has a time for every verse and a file as long as its times say,
/// and about 40 places where a verse ends were compared with the sound of each recording. What did
/// not pass is not here, or is among a recording's missing suras.
///
/// A line is `id|code|Arabic name|English name|way of reciting|megabytes|suras not to be had`; the
/// ones with a `*` are shown first.
const suraRecitationList = '''
*97|maher-muaiqly/r1|ماهر المعيقلي|Maher Al Meaqli|murattal|652|
*98|maher-muaiqly/r2|ماهر المعيقلي|Maher Al Meaqli|muallim|60|2-77
*125|maher-muaiqly/r3|ماهر المعيقلي|Maher Al Meaqli|mujawwad|937|
*29|saad-ghamdi/r1|سعد الغامدي|Saad Al-Ghamdi|murattal|714|
*5|ahmad-ajmi/r1|أحمد بن علي العجمي|Ahmad Al-Ajmy|murattal|760|
*89|yasser-dosari/r1|ياسر الدوسري|Yasser Al-Dosari|murattal|742|
*83|nasser-qatami/r1|ناصر القطامي|Nasser Alqatami|murattal|777|
*102|muhammad-luhaidan/r1|محمد اللحيدان|Mohammed Al-Lohaidan|murattal|730|
*20|khalid-jalil/r1|خالد الجليل|Khalid Al-Jileel|murattal|669|
*78|fares-abbad/r1|فارس عباد|Fares Abbad|murattal|675|
*104|muhammad-ayyub/r1|محمد أيوب|Mohammed Ayyub|murattal|935|
*181|bandar-baleela/r1|بندر بليله|Bandar Balilah|murattal|759|
*12|idrees-abkar/r1|إدريس أبكر|Idrees Abkr|murattal|872|
*60|abdullah-juhani/r1|عبدالله عواد الجهني|Abdullah Al-Johany|murattal|589|
*72|ali-hudhaifi/r1|علي بن عبدالرحمن الحذيفي|Ali Alhuthaifi|murattal|863|
*74|ali-jaber/r1|علي جابر|Ali Jaber|murattal|718|
*58|abdullah-basfar/r1|عبدالله بصفر|Abdullah Basfer|murattal|733|
*116|mahmoud-banna/r1|محمود علي البنا|Mahmoud Ali Albanna|murattal|779|
*117|mahmoud-banna/r2|محمود علي البنا|Mahmoud Ali Albanna|mujawwad|1954|
*120|mustafa-ismail/r1|مصطفى إسماعيل|Mustafa Ismail|murattal|828|
*206|islam-sobhi/r1|إسلام صبحي|Islam Sobhi|murattal|738|37,39-40,45,65
*42|salah-budair/r1|صلاح البدير|Salah Albudair|murattal|622|
*65|abdulmohsen-qasim/r1|عبدالمحسن القاسم|Abdulmohsen Al-Qasim|murattal|598|
*45|salah-bukhatir/r1|صلاح بو خاطر|Slaah Bukhatir|murattal|680|
*139|adel-kalbani/r1|عادل الكلباني|Adel Al-Khalbany|murattal|621|
*184|raad-kurdi/r1|رعد محمد الكردي|Raad Al Kurdi|murattal|863|4,16
*192|hazza-balushi/r1|هزاع البلوشي|Hazza Al-Balushi|murattal|401|2-5,7,9-11,16,23-24,26-28,33,48,58-60,62,64-66
*199|mansour-salimi/r1|منصور السالمي|Mansour Al-Salemi|murattal|848|
*218|abdullah-kamel/r1|عبدالله كامل|Abdullah Kamel|murattal|905|
*24|khalifa-tunaiji/r1|خليفة الطنيجي|Khalifa Altunaiji|murattal|790|
*106|muhammad-jibreel/r1|محمد جبريل|Mohammed Jibreel|murattal|763|
172|ahmad-hudhaifi/r1|أحمد الحذيفي|Ahmad Alhuthaifi|murattal|682|33,37,40,46
6|ahmad-hawashi/r1|أحمد الحواشي|Ahmad Al-Hawashi|murattal|654|
205|ahmad-suwailem/r1|أحمد السويلم|Ahmed Al-Swailem|murattal|641|
212|ahmad-nufais/r1|أحمد النفيس|Ahmad Al Nufais|murattal|892|1
168|ahmad-tarabulsi/r2|أحمد خضر الطرابلسي|Ahmad Khader Al-Tarabulsi|murattal|832|
209|ahmad-shaheen/r1|أحمد خليل شاهين|Ahmad Shaheen|murattal|828|
217|ahmad-deeban/r1|أحمد ديبان|Ahmad Deban|murattal|784|
7|ahmad-saud/r1|أحمد سعود|Ahmad Saud|murattal|19|1-84
8|ahmad-saber/r1|أحمد صابر|Ahmad Saber|murattal|754|
129|ahmad-humaid/r1|أحمد طالب بن حميد|Ahmad Talib bin Humaid|murattal|598|9,14,16-17,23-24,33
170|ahmad-amer/r1|أحمد عامر|Ahmed Amer|murattal|815|
240|ahmad-masarawi/r1|أحمد عيسى المعصراوي|Ahmad Issa Al Maasaraawi|murattal|784|
9|ahmad-naina/r1|أحمد نعينع|Ahmad Nauina|murattal|871|
136|akhil-rawa/r1|أخيل عبدالحي روا|Akhil Abdulhayy Rawa|murattal|25|1-49,53-55,57-114
137|zamri-abdullah/r1|أستاذ زامري|Ustaz Zamri|murattal|27|1-31,33-43,45-54,57-60,62-66,68-75,77-114
10|akram-alaqmi/r1|أكرم العلاقمي|Akram Alalaqmi|murattal|809|
265|anas-emadi/r1|أنس العمادي|Anas Alemadi|murattal|739|
1|ibrahim-akhdar/r1|إبراهيم الأخضر|Ibrahim Al-Akdar|murattal|966|
2|ibrahim-jibreen/r1|إبراهيم الجبرين|Ibrahim Al-Jebreen|murattal|617|5,9,11,28-29,42-43
143|ibrahim-jormy/r1|إبراهيم الجرمي|Ibrahim Aljormy|murattal|826|
193|ibrahim-dosari/r2|إبراهيم الدوسري|Ibrahim Aldosari|murattal|959|
171|ibrahim-saadan/r1|إبراهيم السعدان|Ibrahem Assadan|murattal|295|2-3,10,13-14,17-18,21-77
300|ibrahim-shahri/r1|إبراهيم الشهري|Ibrahim Al-Shahri|murattal|782|15
3|ibrahim-asiri/r1|إبراهيم العسيري|Ibrahim Al-Asiri|murattal|875|46
11|husayni-azazi/r1|الحسيني العزازي|Alhusayni Al-Azazi|muallim|194|1-57
13|zain-ahmad/r1|الزين محمد أحمد|Alzain Mohammad Ahmad|murattal|668|
15|ashri-omran/r1|العشري عمران|Alashri Omran|murattal|774|65
299|waleed-shamsan/r1|الوليد الشمسان|Alwaleed Alshamsan|murattal|221|1-7,9-16,18,21-23,27-28,34,38-40,46,61,69,71-74,77-80,83-84,87-92
207|badr-turki/r1|بدر التركي|Bader Alturki|murattal|724|
219|peshawa-kurdi/r1|بيشه وا قادر الكردي|Peshawa Qadr Al-Kurdi|murattal|720|
17|tawfeeq-sayegh/r1|توفيق الصايغ|Tawfeeq As-Sayegh|murattal|734|
162|jamaluddin-zailai/r1|جمال الدين الزيلعي|Jamal Addeen Alzailaie|murattal|30|2-18,20-31,33-53,55-66,68-69,71-72,74-90,92-114
18|jamal-abdullah/r1|جمال شاكر عبدالله|Jamal Shaker Abdullah|murattal|647|
150|jamaan-osaimi/r1|جمعان العصيمي|Jamaan Alosaimi|murattal|694|
297|junaid-abdullah/r1|جنيد آدم عبدالله|Junaid Adam Abdullah|murattal|645|7
142|hatem-waer/r1|حاتم فريد الواعر|Hatem Fareed Alwaer|murattal|753|
294|hassan-daghriri/r1|حسن الدغريري|Hassan Aldaghriri|murattal|757|
250|hassan-saleh/r1|حسن صالح|Hasan Saleh|murattal|697|42
141|hussain-sheikh/r1|حسين آل الشيخ|Hussain Alshaik|murattal|171|1,3-7,9-12,15-21,23-31,33-35,37,39-43,46-48,51-53,56,58-61,67-71,74,83-84,86,88
19|hamad-daghriri/r1|حمد الدغريري|Hamad Al Daghriri|murattal|350|1,3-11,14-18,20,22,24-26,28,30,32-35,37
298|khalid-ziyadi/r1|خالد الزيادي|Khalid Alziyadi|murattal|902|
201|khalid-sharekh/r1|خالد الشارخ|Khalid Alsharekh|murattal|462|1,20-67,99
182|khalid-shuraimi/r1|خالد الشريمي|Khalid Al-Shoraimy|murattal|81|1-42
187|khalid-ghamdi/r1|خالد الغامدي|Khalid Algamdi|murattal|515|2,4,7,9,13-14,38,44,48,56,72,74,76,78-79,81,84,96,100
21|khalid-qahtani/r1|خالد القحطاني|Khaled Al-Qahtani|murattal|794|1
138|khalid-mohanna/r1|خالد المهنا|Khalid Almohana|murattal|862|
23|khalid-wahaibi/r1|خالد الوهيبي|Khalid Al-Wehabi|murattal|342|2,21-23,26-28,33-114
22|khalid-abdulkafi/r1|خالد عبدالكافي|Khalid Abdulkafi|murattal|643|
246|khalid-mohammadi/r1|خالد كريم محمدي|Khalid Mohammadi|murattal|781|
25|dawood-hamza/r1|داود حمزة|Dawood Hamza|murattal|744|
191|rami-duais/r1|رامي الدعيس|Rami Aldeais|murattal|697|
214|rachid-belalia/r2|رشيد بلعالية|Rachid Belalya|murattal|23|1-45,51-114
153|rogayah-sulong/r1|رقية سولونق|Rogayah Sulong|murattal|29|1-35,37-114
188|ramadan-shakoor/r1|رمضان شكور|Ramadan Shakoor|murattal|321|4-8,11,15-22,25,27-28,30-34,37-38,41,44-46,52-56,61-62,64-67,73-81,110
28|zakaria-hamama/r1|زكريا حمامة|Zakaria Hamamah|murattal|33|1-31,33-35,37-43,45-55,57-66,68-75,77-84,86-114
32|zaki-daghistani/r1|زكي داغستاني|Zaki Daghistani|murattal|1027|
33|sami-hassan/r1|سامي الحسن|Sami Al-Hasn|murattal|105|2-18,21-23,25,28-31,33,35-49,51-54,56-80,83-85,89-90,96,98-101,103,106-108,113-114
34|sami-dosari/r1|سامي الدوسري|Sami Al-Dosari|murattal|233|1,3-7,10-11,15-28,36-38,42-77
210|saad-muqrin/r1|سعد المقرن|Saad Almqren|murattal|499|40
249|salman-siddiq/r1|سلمان الصديق|Salman Alsadeiq|murattal|785|42
195|salman-otaibi/r1|سلمان العتيبي|Salman Alotaibi|murattal|286|4-9,12-13,15-18,20-22,24,26-31,33-35,37,39,41-45,47-51,53-54,57,60,65
31|sahl-yassin/r1|سهل ياسين|Sahl Yassin|murattal|704|
245|sayed-hashemi/r1|سيد أحمد هاشمي|Sayed Ahmad Hashemi|murattal|824|
35|sayed-ramadan/r1|سيد رمضان|Sayeed Ramadan|murattal|709|22
155|saidin-abdulrahman/r1|سيدين عبدالرحمن|Saidin Abdulrahman|murattal|5|1-74,76-114
37|shirzad-taher/r1|شيرزاد عبدالرحمن طاهر|Shirazad Taher|murattal|832|
38|saber-abdulhakam/r1|صابر عبدالحكم|Saber Abdulhakm|murattal|681|
276|saber-abdulhakam/r5|صابر عبدالحكم|Saber Abdulhakm|mujawwad|939|
277|saber-abdulhakam/r6|صابر عبدالحكم|Saber Abdulhakm|muallim|836|
40|saleh-talib/r1|صالح آل طالب|Saleh Al-Talib|murattal|90|2-24,26-33,35-37,40-43,48-54,62-69,71,87-114
251|saleh-shamrani/r1|صالح الشمراني|Saleh Alshamrani|murattal|647|13,43,79
39|saleh-sahood/r1|صالح الصاهود|Saleh Alsahood|murattal|774|
257|saleh-quraishi/r1|صالح القريشي|Saleh Alquraishi|murattal|950|
41|saleh-habdan/r1|صالح الهبدان|Saleh Al-Habdan|murattal|767|
43|salah-hashim/r1|صلاح الهاشم|Salah Alhashim|murattal|769|
200|salah-musalli/r1|صلاح مصلي|Salah Musali|murattal|66|1-49,51-66
46|adel-rayyan/r1|عادل ريان|Adel Ryyan|murattal|723|
309|asim-luhaidan/r1|عاصم اللحيدان|Asim Al-Luhaidan|murattal|786|
128|abdulelah-aoun/r1|عبدالإله بن عون|Abdulelah bin Aoun|murattal|758|
47|abdulbari-thubaiti/r1|عبدالبارئ الثبيتي|Abdelbari Al-Toubayti|murattal|570|
48|abdulbari-muhammad/r1|عبدالبارئ محمد|Abdulbari Mohammad|murattal|1047|
147|abdulbari-muhammad/r2|عبدالبارئ محمد|Abdulbari Mohammad|muallim|1027|2-4,6-26
304|abdulbadi-ghailan/r1|عبدالبديع غيلان|Abdulbadi Ghailan|murattal|715|5
127|abdulrahman-suwayid/r1|عبدالرحمن السويّد|Abdulrahman Alsuwayid|murattal|714|10
253|abdulrahman-shahat/r1|عبدالرحمن الشحات|Abdulrahman Alshahhat|murattal|652|30
186|abdulrahman-oosi/r1|عبدالرحمن العوسي|Abdulrahman Aloosi|murattal|793|
194|abdulrahman-majed/r1|عبدالرحمن الماجد|Abdulrahman Al-Majed|murattal|686|
302|abdulrahman-badr/r1|عبدالرحمن بن عبدالرزاق البدر|Abdul Rahman bin Abdul Razzaq Al Badr|murattal|670|
211|abdulrasheed-sufi/r3|عبدالرشيد صوفي|Abdulrasheed Soufi|murattal|703|
53|abdulaziz-ahmad/r1|عبدالعزيز الأحمد|Abdul Aziz Al-Ahmad|murattal|564|55
233|abdulaziz-turki/r1|عبدالعزيز التركي|Abdulaziz Alturki|murattal|744|
54|abdulaziz-zahrani/r1|عبدالعزيز الزهراني|Abdulaziz Az-Zahrani|murattal|922|
215|abdulaziz-asiri/r1|عبدالعزيز العسيري|Abdulaziz Alasiri|murattal|876|1,29,33-34,38,41-44,46-48,50,58-62,64-65,68,74,79,82,84-85,90-92,94-98,100,102-106,108-109,111,113-114
267|abdulkareem-hazmi/r1|عبدالكريم الحازمي|Abdulkareem Alhazmi|murattal|651|2
55|abdullah-buraimi/r1|عبدالله البريمي|Abdullah Al-Burimi|murattal|167|2-18,20-22,26-30,33-35,37-48,51-54,56,114
56|abdullah-buaijan/r1|عبدالله البعيجان|Abdullah Albuajan|murattal|619|20
198|abdullah-khalaf/r1|عبدالله الخلف|Abdullah Al-Khalaf|murattal|652|
303|abdullah-qarafi/r1|عبدالله القرافي|Abdullah Alqarafi|murattal|811|
169|abdullah-kandari/r1|عبدالله الكندري|Abdullah Al-Kandari|murattal|776|
269|abdullah-mishal/r1|عبدالله المشعل|Abdullah Al-Mishal|murattal|57|1-7,9-13,15-40,42-48,57-114
57|abdullah-matrood/r1|عبدالله المطرود|Abdullah Al-Mattrod|murattal|826|
197|abdullah-mousa/r1|عبدالله الموسى|Abdullah Al-Mousa|murattal|749|
237|abdullah-mousa/r2|عبدالله الموسى|Abdullah Al-Mousa|muallim|74|2-77
232|abdullah-bukhari/r1|عبدالله بخاري|Abdullah Bukhari|murattal|247|3-35,41,58
59|abdullah-khayyat/r1|عبدالله خياط|Abdullah Khayyat|murattal|565|
235|abdullah-abdal/r1|عبدالله عبدل|Abdullah Abdal|murattal|885|
61|abdullah-ghailan/r1|عبدالله غيلان|Abdullah Qaulan|murattal|800|28
157|abdullah-fahmi/r1|عبدالله فهمي|Abdullah Fahmi|murattal|13|2-52,54-74,76-114
189|abdulmajeed-arkani/r1|عبدالمجيد الأركاني|Abdulmajeed Al-Arkani|murattal|149|1-11,13,16-17,20,23-39,41-49,51-55,57-75,77
64|abdulmohsen-harthi/r1|عبدالمحسن الحارثي|Abdulmohsin Al-Harthy|murattal|696|
67|abdulmohsen-obaikan/r1|عبدالمحسن العبيكان|Abdulmohsin Al-Obaikan|murattal|549|1
66|abdulmohsen-askar/r1|عبدالمحسن العسكر|Abdulmohsin Al-Askar|murattal|64|1,3-6,8-54,56-114
266|abdulmalik-askar/r1|عبدالملك العسكر|Abdulmalik Alaskar|murattal|35|1-29,31-35,37-39,41-68,72-74,76-114
68|abdulhadi-kanakeri/r1|عبدالهادي أحمد كناكري|Abdulhadi Kanakeri|murattal|801|
69|abdulwadood-haneef/r1|عبدالودود حنيف|Abdulwadood Haneef|murattal|537|
70|abdulwali-arkani/r1|عبدالولي الأركاني|Abdulwali Al-Arkani|murattal|703|1
180|othman-ansari/r1|عثمان الأنصاري|Othman Al-Ansary|murattal|331|1,8-39,45,57,70-73
71|ali-abuhashim/r1|علي أبو هاشم|Ali Abo-Hashim|murattal|107|1-10,13-17,20,22-24,26-49,58-114
75|ali-souissi/r1|علي حجاج السويسي|Ali Hajjaj Alsouasi|murattal|889|
305|alijon-hamdan/r1|عليجان قوري حمدان|Alijon Qori|murattal|886|
76|imad-hafez/r1|عماد زهير حافظ|Emad Hafez|murattal|832|
213|omar-duraiwiz/r1|عمر الدريويز|Omar Al Darweez|murattal|926|
254|issa-sanankoua/r1|عيسى عمر سناكو|Issa Omar Sanankoua|murattal|757|1
244|fouad-khamiri/r1|فؤاد الخامري|Fouad Alkhamery|murattal|523|
79|fahad-otaibi/r1|فهد العتيبي|Fahad Al-Otaibi|murattal|25|1-49,51-55,57-68,70-71,77-114
80|fahad-kandari/r1|فهد الكندري|Fahad Al-Kandari|murattal|333|3-5,7-13,15-16,20-21,24-29,32-35,37-41,43-50,65
81|fawaz-kaabi/r1|فواز الكعبي|Fawaz Alkabi|murattal|514|19-20,24,27,31-32,34,37-38,42-48,50-53,60-61,64-65,68-72,74-77,79-86,88-108,110-111,113-114
258|faisal-hajri/r1|فيصل الهاجري|Faisal Al-Hajry|murattal|880|
82|lafi-oni/r1|لافي العوني|Lafi Al-Oni|murattal|495|1-2,4-7,25-26,34,46-66
131|majed-zamil/r1|ماجد الزامل|Majed Al-Zamil|murattal|680|
95|majed-anazi/r1|ماجد العنزي|Majed Al-Enezi|murattal|705|2
248|malallah-jaber/r1|مال الله عبدالرحمن الجابر|Mal-Allah Abdulrhman Aljaber|murattal|789|
132|maher-shakhashiro/r1|ماهر شخاشيرو|Maher Shakhashero|murattal|633|
203|muhammad-bukhait/r1|محمد البخيت|Mohammad Albukheet|murattal|865|
100|muhammad-barrak/r1|محمد البراك|Mohammed Al-Barrak|murattal|147|2-11,13,15-35,38-43,46-49,58-66
158|muhammad-hafiz/r1|محمد الحافظ|Muhammad Al-Hafiz|murattal|24|2-18,20-30,32-114
306|muhammad-zubaidi/r1|محمد الزبيدي|Mohammed Al-Zubaidi|murattal|813|
301|muhammad-tablawi/r2|محمد الطبلاوي|Mohamed al-Tablawi|mujawwad|1951|
295|muhammad-faqih/r1|محمد الفقيه|Muhammad Al Faqih|murattal|617|37,43,53-54
103|muhammad-muhaisni/r1|محمد المحيسني|Mohammed Al-Muhasny|murattal|600|
133|muhammad-monshed/r1|محمد المنشد|Mohammad AlMonshed|murattal|741|78-79,89,100
291|muhammad-burhaji/r1|محمد برهجي|Muhammad Burhaji|murattal|702|
159|muhammad-ali/r1|محمد حفص علي|Mohammed Hafas Ali|murattal|1|2-114
190|muhammad-khalil/r1|محمد خليل القارئ|Mohammad Khalil Al-Qari|murattal|710|
160|muhammad-anuar/r1|محمد خير النور|Muhammed Khairul Anuar|murattal|31|2-11,13-18,20-30,32-114
308|muhammad-dibirov/r1|محمد ديبيروف|Mohammad Dibirov|murattal|234|1,3-11,14-16,21-23,25,27-30,33-35,38-40,42-43,45-52,54,57-66,68-69,71,73-75,77-78,80-114
166|muhammad-shareef/r1|محمد رشاد الشريف|Mohammad Rashad Alshareef|murattal|866|
105|muhammad-shah/r1|محمد صالح عالم شاه|Mohammad Saleh Alim Shah|murattal|643|
109|muhammad-minshawi/r3|محمد صديق المنشاوي|Mohamed Siddiq al-Minshawi|muallim|1511|3
110|muhammad-abdulkareem/r1|محمد عبدالكريم|Mohammad Abdullkarem|murattal|672|
173|muhammad-khan/r1|محمد عثمان خان|Mohammed Osman Khan|murattal|690|
144|mahmoud-rifai/r1|محمود الرفاعي|Mahmood Al rifai|murattal|768|
310|mahmoud-harfoush/r1|محمود حرفوش|Mahmoud Harfoush|murattal|849|
114|mahmoud-husary/r2|محمود خليل الحصري|Mahmoud Khalil al-Husary|mujawwad|1788|
228|mahmoud-abdulhakam/r1|محمود عبدالحكم|Mahmoud Abdul Hakam|murattal|902|
234|mukhtar-haj/r1|مختار الحاج|Mukhtar Al-Haj|murattal|802|
121|mustafa-lahouni/r1|مصطفى اللاهوني|Mustafa Al-Lahoni|murattal|783|
122|mustafa-azzawi/r1|مصطفى رعد العزاوي|Mustafa raad Alazawy|murattal|729|
123|muammar-za/r1|معمر الأندونيسي|Muammar Al-Indonesi|murattal|30|1-35,37-92,95-96,98-100,102-108,112-114
165|moeedh-harthi/r1|معيض الحارثي|Moeedh Alharthi|murattal|592|
151|muftah-saltani/r3|مفتاح السلطني|Muftah Alsaltany|murattal|620|
140|musa-bilal/r1|موسى بلال|Mousa Bilal|murattal|603|
145|nasser-obaid/r1|ناصر العبيد|Nasser Al obaid|murattal|240|1-2,4-6,8-9,11-12,16-18,20,22-24,28-31,33-34,42-66
202|nasser-asfour/r1|ناصر العصفور|Nasser Alosfor|murattal|652|
204|nasser-majed/r1|ناصر الماجد|Nasser Almajed|murattal|624|6
84|nabil-rifai/r1|نبيل الرفاعي|Nabil Al Rifay|murattal|703|
222|nadhir-maliki/r1|نذير المالكي|Nathier Almalki|murattal|756|
85|neama-hassan/r1|نعمة الحسان|Neamah Al-Hassan|murattal|881|
255|haroon-baqai/r1|هارون بقائي|Haroon Baqai|murattal|59|2-55,57-61,63-66
243|hashim-abudalal/r1|هاشم أبو دلال|Hashim Abu Dalal|murattal|703|28
208|haitham-jadani/r1|هيثم الجدعاني|Hitham Aljadani|murattal|636|5,18,22,42,58-60,65-66,71,73-74,86
224|haitham-dukhain/r1|هيثم الدخين|Haitham Aldukhain|murattal|813|
146|wasel-methen/r1|واصل المذن|Wasel Almethen|murattal|71|1-7,10-35,37,39-41,43-44,46-49,51-58,61-114
183|wadee-yamani/r1|وديع اليمني|Wadeea Al-Yamani|murattal|840|
176|wishear-arbili/r1|وشيار حيدر اربيلي|Wishear Hayder Arbili|murattal|19|1-54,57-114
87|waleed-dulaimi/r1|وليد الدليمي|Walid Al-Dulaimi|murattal|194|2-7,9-10,13-18,20-30,32-36,38,40,42-44,46-47,55-62,64-69,71-74,76-77
91|yasser-faylakawi/r1|ياسر الفيلكاوي|Yasser Al-Faylakawi|murattal|659|13,25,38,40,42-43,45-55,57-66,112
90|yasser-qurashi/r1|ياسر القرشي|Yasser Al-Qurashi|murattal|854|
135|yasser-salama/r1|ياسر سلامة|Yasser Salamah|murattal|751|
93|yahya-hawwa/r1|يحيى حوا|Yahya Hawwa|murattal|687|
174|youssef-edghouch/r1|يوسف الدغوش|Youssef Edghouch|murattal|21|1-66,68-70,72-74,76-77,79-81,83-84,86,89,93-99,101-104
94|yousef-shoaey/r1|يوسف الشويعي|Yousef Alshoaey|murattal|796|
293|yousef-aidarous/r1|يوسف العيدروس|Yusuf ALaidroos|murattal|792|1
161|yousef-ahmad/r1|يوسف بن نوح أحمد|Yousef Bin Noah Ahmad|murattal|649|
''';

/// Those in the readings of Warsh and Qalun from Nafi, listed the same way. Their verses are the ones
/// of the Madani count, as in the app's text of each.
///
/// Checked on 2026-12-26 like the others, at 24 to 80 verse ends of each. Left out are Warsh by way of
/// al-Asbahani, which is not the text here, recordings of part of the mushaf, and those that go on
/// from most verses to the next without a pause or whose times are often off.
const warshRecitationList = '''
*115|mahmoud-husary/r3|محمود خليل الحصري|Mahmoud Khalil al-Husary|murattal|1282|
*50|abdulbasit-abdulsamad/r2|عبد الباسط عبد الصمد|Abdul Basit Abdul Samad|murattal|997|
*148|ibrahim-dosari/r1|إبراهيم الدوسري|Ibrahim Aldosari|murattal|1096|
*16|laayoun-kouchi/r1|العيون الكوشي|Aloyoon Al-Koshi|murattal|767|
*77|omar-kazabri/r1|عمر القزابري|Omar Al-Qazabri|murattal|911|
14|yassen-jazairi/r1|القارئ ياسين|Al-Qaria Yassen|murattal|819|
27|rachid-belalia/r1|رشيد بلعالية|Rachid Belalya|murattal|731|31
252|ahmad-deeban/r7|أحمد ديبان|Ahmad Deban|murattal|889|
307|abdelmoujib-benkirane/r1|عبد المجيب بنكيران|Abdelmoujib Benkirane|murattal|730|13
''';

const qalunRecitationList = '''
*221|mahmoud-husary/r5|محمود خليل الحصري|Mahmoud Khalil al-Husary|murattal|1121|
*73|ali-hudhaifi/r2|علي بن عبدالرحمن الحذيفي|Ali Alhuthaifi|murattal|766|56
*167|ahmad-tarabulsi/r1|أحمد خضر الطرابلسي|Ahmad Khader Al-Tarabulsi|murattal|935|
274|saber-abdulhakam/r3|صابر عبدالحكم|Saber Abdulhakm|murattal|805|
280|saber-abdulhakam/r9|صابر عبدالحكم|Saber Abdulhakm|mujawwad|1469|
231|ahmad-deeban/r5|أحمد ديبان|Ahmad Deban|murattal|762|
88|waleed-naehi/r1|وليد النائحي|Waleed Alnaehi|murattal|691|
226|muhammad-qeniwa/r1|محمد الأمين قنيوة|Mohammed Al-Amin Qeniwa|murattal|827|
242|ibrahim-kshidan/r1|إبراهيم كشيدان|Ibrahim Kshidan|murattal|706|
''';
