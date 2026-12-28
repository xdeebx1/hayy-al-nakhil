# جدول تغطية الأصول — حيّ النخيل

كل مجموعة سطح وكل موديل نبات في المكتبة، والمكان الذي يُستخدم فيه. التصنيف اللوني لمجموعات ambientCG مأخوذ من قياس ألوان صورها المنشورة (`tools/classify_textures.py`)، مش من الاسم. أي أصل مش داخل الجدول بشكل صحيح مذكور بسببه في آخر الملف.

## الحصيلة

| النوع | العدد | مستخدم | مؤجّل لمرحلة المباني | غير مستخدم |
|---|---|---|---|---|
| surface set | 39 | 39 | 0 | 0 |
| model | 58 | 58 | 0 | 0 |
| sky hdr | 22 | 22 | 0 | 0 |
| other | 145 | 0 | 145 | 0 |
| doc | 1 | 1 | 0 | 0 |

الإجمالي: 265 صف، 120 مستخدم الآن، 145 مؤجّل لمرحلة المباني (مباني ومقتنيات وشخصيات — مش بيئة)، 0 غير مستخدم.

## 1. مجموعات الأسطح (39 مجموعة، 103 ملف)

كل مجموعة = خمس خرائط (diff / nor / rough / ao / disp) وتُركَّب كطبقة Terrain واحدة.

| المجموعة | التصنيف المقاس | السطح | المناطق | الاستخدام |
|---|---|---|---|---|
| Asphalt025C | asphalt/dark | main road asphalt | DOWNTOWN MIDTOWN COASTAL_HWY | primary carriageways, 9-12 m streets |
| Ground031 | grey rock/gravel | grey gravel | INDUSTRIAL CITY_HILLS | yards, scree edges |
| Ground033 | sand/mixed | sand/mixed ground | BEACH_STRIP DESERT_VILLAGE | beach and desert ground |
| Ground048 | asphalt/dark | compacted dark ground | INDUSTRIAL DIRT_AIRSTRIP | industrial hardstanding, airstrip |
| Ground057 | sand/mixed | sand/mixed ground | DESERT_VILLAGE NW_COASTAL_TOWN | desert village ground, coastal town |
| Ground061 | grey rock/gravel | light gravel | CITY_HILLS COASTAL_HWY | hill tracks, coastal verge |
| Ground068 | soil/earth | soil/earth | FARMLAND SUBURBS | farmland soil, suburban verges |
| Ground092A | light stone/concrete | light concrete/stone | PORT DOWNTOWN MIDTOWN | port apron, pavements, plazas |
| Ground093C | light stone/concrete | light concrete/stone | PORT INDUSTRIAL MIDTOWN | pavements, yards |
| Ground094C | grey rock/gravel | grey stone | CITY_HILLS INDUSTRIAL | mountain foot, industrial edges |
| Ground097 | sand/mixed | coarse sand | BEACH_STRIP DESERT_VILLAGE | dunes, beach backshore |
| Ground104 | soil/earth | soil/earth | FARMLAND | ploughed fields |
| Ground109 | soil/earth | soil/earth | FARMLAND DESERT_VILLAGE | field margins, village yards |
| Ground111 | soil/earth | soil/earth | FARMLAND COASTAL_HWY | rural tracks |
| Road007 | asphalt/dark | district street asphalt | DOWNTOWN MIDTOWN CENTRAL_RES WEST_RES | city streets |
| Road008A | asphalt/dark | district street asphalt | DOWNTOWN MIDTOWN CENTRAL_RES | city streets, lighter wear |
| Road009C | asphalt/dark | district street asphalt | CENTRAL_RES WEST_RES SUBURBS | residential streets |
| Road012A | asphalt/dark | district street asphalt | WEST_RES SUBURBS | residential streets |
| Road013A | asphalt/dark | district street asphalt | FARMLAND DESERT_VILLAGE NW_COASTAL_TOWN | rural and village roads |
| Rock029 | soil/earth | brown rock | CITY_HILLS DESERT_VILLAGE | mountain and desert rock |
| Rock051 | grey rock/gravel | grey rock | CITY_HILLS | mountain slopes |
| Rock060 | grey rock/gravel | grey rock | CITY_HILLS | mountain scree |
| Rock063 | grass/vegetation | rock with vegetation | CITY_HILLS FARMLAND | hill margins, farmland ridge |
| aerial_mud_1 |  | river mud | DOWNTOWN FARMLAND COASTAL_HWY | river banks and the wet margin |
| damp_beach_sand_02 |  | wet beach sand | BEACH_STRIP | waterline band, wet sand |
| dense_sand |  | dense sand | DESERT_VILLAGE | desert interior |
| dirt_aerial_02 |  | dirt | FARMLAND DESERT_VILLAGE | field tracks, village ground |
| forrest_sand_01 |  | forest floor sand | SUBURBS FARMLAND | suburban woodland, farmland edges |
| mud_cracked_dry_03 |  | cracked dry mud | DESERT_VILLAGE DIRT_AIRSTRIP | dry riverbeds, airstrip margins |
| mud_cracked_dry_riverbed_002 |  | riverbed mud | FARMLAND COASTAL_HWY | the river bed above the waterline |
| muddy_tracks |  | muddy tracks | FARMLAND COASTAL_HWY | farm tracks after rain |
| park_sand |  | park sand/grit | DOWNTOWN MIDTOWN CENTRAL_RES WEST_RES SUBURBS | park paths, playgrounds, verges |
| red_sand |  | red sand | DESERT_VILLAGE | desert village surroundings |
| road_damaged |  | worn asphalt | INDUSTRIAL DIRT_AIRSTRIP | industrial yards, airstrip apron |
| road_damaged_2 |  | worn asphalt | INDUSTRIAL COASTAL_HWY | service roads |
| sand_01 |  | sand | BEACH_STRIP DESERT_VILLAGE | beach and desert surface |
| sand_02 |  | sand | BEACH_STRIP DESERT_VILLAGE | beach and desert surface |
| sand_03 |  | sand | BEACH_STRIP DESERT_VILLAGE | beach and desert surface |
| sandy_gravel_02 |  | sandy gravel | BEACH_STRIP NW_COASTAL_TOWN INDUSTRIAL | beach transitions, coastal town lanes, yards |


## 2. النباتات والأشجار


**beach and corniche props** — المناطق: BEACH_STRIP NW_COASTAL_TOWN

| الموديل |
|---|
| beach_0568e29734b44e9e9e796c2a540fd921_gltf |
| beach_0637a559fcf2495aae5cf3e645eca29c_gltf |
| beach_1014ad7c8a4c4aa8ba5e88fc6151aa4f_gltf |
| beach_33c9cef085304c6cbbbe3d73eee93dcc_gltf |
| beach_472c3e97f5fc4018a46096d636c89fcc_gltf |
| beach_6963ad3878b44acd9fd23115ab22b83c_gltf |
| beach_6e0e5cc33a1542679f8383e9e260eb90_gltf |
| beach_7c5a2ca6be8a4f1693cf5710567b39e7_gltf |
| beach_8707a73922004d5f8b67088b91a7a393_gltf |
| beach_9996efe435154034b64757578543c8af_gltf |
| beach_c9822afe3d9f4b4d8874744022a38d2e_gltf |
| beach_da9838a86f594664b1dc4dba7edf1fe2_gltf |


**broadleaf street and garden trees in the residential districts and on the corniche** — المناطق: SUBURBS WEST_RES BEACH_STRIP

| الموديل |
|---|
| island_tree_01_2k_gltf |
| island_tree_01_gltf_2k_split |
| island_tree_02_2k_gltf |


**coastal planting** — المناطق: BEACH_STRIP NW_COASTAL_TOWN

| الموديل |
|---|
| tropical_plants_pack_M02P_sketchfab_gltf |


**desert village and dune props** — المناطق: DESERT_VILLAGE BEACH_STRIP

| الموديل |
|---|
| desert_0abbd5ee9c404913bc815b7d59a505e3_gltf |
| desert_0fbd27c662134e02a5a65aac2e9fe227_gltf |
| desert_5206d4d96c2d428b9c1f7ee0e13bcffb_gltf |
| desert_6ef549171a894560ad5d70cfad87343e_gltf |
| desert_867910e78d674d608909aa5001b0064f_gltf |
| desert_9f57bca156e14cff9e4e316a9ccc3e0d_gltf |
| desert_ab6b2d95c6a4463eae46347ffc226c79_gltf |
| desert_c3513bb3daeb4ebfba8954367fb85a14_gltf |
| desert_cb86b13283fd4de4ba30dd33339bde64_gltf |
| desert_e14789cd308a471f9f170cfecacff0ed_gltf |
| desert_e52a730cae444a80b85ff1ee5bd20879_gltf |
| desert_f0e424595ce14df9b82c35b658beb882_gltf |


**farm buildings, silos, field props** — المناطق: FARMLAND

| الموديل |
|---|
| farmland_050da96352c44d4b8ebaeceda76f6b0a_gltf |
| farmland_2208aa30e98f44c3a00549247b33a3ed_gltf |
| farmland_258a629cccda460dbc946aa70d44970e_gltf |
| farmland_286ca000c2eb42ccbf2238e1351fbf66_gltf |
| farmland_2915246f92634bde9bba64b25b781f5e_gltf |
| farmland_580186ac3b8446c596be3755fc24ef4c_gltf |
| farmland_7a238da3d07a48db940aa25012cfe910_gltf |
| farmland_b4a9f2991bad44fdaab0ccd8c202d085_gltf |
| farmland_b57ac42eb50d4a31bb644bf2afa70658_gltf |
| farmland_ba341c4ce89647ea9f6996ec58e3eacf_gltf |
| farmland_d8728ba46e794204b6089655f979089e_gltf |
| farmland_e4cdf59e867a4e3ca1cd49cf19ca19c2_gltf |


**field and verge flowers** — المناطق: FARMLAND SUBURBS

| الموديل |
|---|
| flower_heliophila_2k_gltf |


**flowering street trees in the residential districts** — المناطق: SUBURBS WEST_RES CENTRAL_RES

| الموديل |
|---|
| jacaranda_tree_2k_gltf |


**lawns, verges, field edges** — المناطق: DOWNTOWN MIDTOWN CENTRAL_RES WEST_RES SUBURBS FARMLAND

| الموديل |
|---|
| grass_bermuda_01_2k_gltf |
| grass_medium_01_2k_gltf |
| grass_medium_02_2k_gltf |


**mountain and hill masses** — المناطق: CITY_HILLS

| الموديل |
|---|
| mountain_1c2983644d6243f7993c3d8cbd11fe0d_gltf |
| mountain_5c0ea9bd09d244fbb1b58fc6d47e81a7_gltf |
| mountain_7465633264c9445bb96452f0ad26a371_gltf |
| mountain_92ef3a61d1244e8186b4129b56e2c83d_gltf |
| mountain_ae45c39f0550467394f4629ce39c45f7_gltf |
| mountain_b7461a9388fc4a6f96726d54df7e641d_gltf |
| mountain_b9220720cec942fd870fd9c8af9c1494_gltf |
| mountain_d1f2ce6f71aa4c19adbdc541cc888194_gltf |
| mountain_e78e91b2ca494e419c05c3384c0a5b17_gltf |
| mountain_e93cc933ea2b47f2bc54380e425a028f_gltf |
| mountain_eb4f6dc9d4e3455ea3435385faf58b60_gltf |
| mountain_f933a4e6d586473da03752fe7158a204_gltf |


**palms along the corniche and the coastal strip** — المناطق: BEACH_STRIP NW_COASTAL_TOWN

| الموديل |
|---|
| coconut_palm_sketchfab_gltf |


## 3. السماء والغيوم (22 ملف HDR)

| الملف | الدور | الاستخدام |
|---|---|---|
| alkantstrand_breakwater_1k | day, sea haze | coast and port sky |
| alkantstrand_breakwater_2k | day, sea haze | coast and port sky |
| blue_lagoon_1k | day, coastal | coastal day sky |
| blue_lagoon_2k | day, coastal | coastal day sky |
| cape_recife_beach_1k | day, coastal | beach and corniche day sky |
| cape_recife_beach_2k | day, coastal | beach and corniche day sky |
| dikhololo_night_4k.hdr | night | night sky, dark with stars |
| kiara_8_sunset_1k | golden hour | sunset sky and warm reflections |
| kiara_8_sunset_2k | golden hour | sunset sky and warm reflections |
| kloofendal_43d_clear_puresky_1k | day, clear | alternate clear day sky |
| kloofendal_43d_clear_puresky_2k | day, clear | alternate clear day sky |
| kloofendal_48d_partly_cloudy_puresky_4k | day, broken cloud | main daytime sky and reflection probe |
| kloppenheim_02_puresky_1k | day, hazy | morning sky |
| kloppenheim_02_puresky_2k | day, hazy | morning sky |
| mealie_road_1k | day, dusty | desert day sky |
| mealie_road_2k | day, dusty | desert day sky |
| pizzo_pernice_puresky_1k | day, alpine clear | alternate clear day |
| pizzo_pernice_puresky_2k | day, alpine clear | alternate clear day |
| qwantani_noon_puresky_1k | day, clear noon | noon sky |
| qwantani_noon_puresky_2k | day, clear noon | noon sky |
| syferfontein_18d_clear_puresky_4k | day, clear | high-noon sky |
| venice_sunset_4k | golden hour | sunset over water |


## 4. المؤجّل لمرحلة المباني (145)

مباني ومقتنيات الشارع والشخصيات — مش بيئة، فمش داخلة جدول تغطية البيئة. تُسنَد في مرحلة توزيع المباني على المناطق الـ14 حسب الجدول في `data/plan_spec.json`.

| الأصل |
|---|
| ArthurMorganPack.rar.part00 |
| ArthurMorganPack.rar.part01 |
| ArthurMorganPack.rar.part02 |
| HitmanV3.2.rar.part00 |
| HitmanV3.2.rar.part01 |
| HitmanV3.2.rar.part02 |
| HitmanV3.2.rar.part03 |
| HitmanV3.2.rar.part04 |
| HitmanV3.2.rar.part05 |
| HitmanV3.2.rar.part06 |
| HitmanV3.2.rar.part07 |
| HitmanV3.2.rar.part08 |
| HitmanV3.2.rar.part09 |
| MaiShiranuiV.rar.part00 |
| MaiShiranuiV.rar.part01 |
| MaiShiranuiV.rar.part02 |
| MaiShiranuiV.rar.part03 |
| american_colonial_house_3e536217e25545448762004ec55f1786_gltf |
| backyard_utility_shed_70154ba65c7d4ba0b5f081fd0eb35f68_gltf |
| building_neo_modular_1497bbc4fed94f87895cc9b922d16691_gltf |
| city_building_downtown_03_45579f49613f445f9df7043885c57740_gltf |
| concrete_column_1146f78522d444419411600bbae32201_gltf |
| concrete_planter_box_sketchfab_gltf |
| condo_low_rise_sketchfab_gltf |
| courthouse_d33ffca5a2014b7eb18ab6b3aa066f68_gltf |
| doric_order_columns_sketchfab_gltf |
| double_brick_apartment_block_1c5ff0638a9a4c63bccce4510b76c66e_gltf |
| downtown_brick_building_809e89fe200f43a3b4f0d8ae07be59e5_gltf |
| dumpster_989ea7f01b924859b3484ee27103e8d9_gltf |
| duplex_house_9bce4b9490ce43b18900e2e99e8ebe66_gltf |
| fence_pack_low_poly_game_ready_f2ed9f555ff64eae95b408409cbff602_gltf |
| fire_station_no_1_87edf04deb28434993274d9f05070865_gltf |
| free_london_kinnaird_house_ff13d8c9407f4796886a689a758dc862_gltf |
| glass_canopy_entrance_a808e7e742f0491284ed8e61296c64f2_gltf |
| high_school_598966bbb00c4f12989ae8126b04324d_gltf |
| highrise_sketchfab_gltf |
| house_fleetwood_design_50_bd4f4d5b7fca476cb7d260a605192bc2_gltf |
| house_x_x_9f70819fed454b6fbe917d8c5e1022e7_gltf |
| hvac_unit_0bf1acaa6f1d4a9bb38cfc91fd115f9c_gltf |
| london_street_objects_sketchfab_gltf |


… و105 أصلًا آخر، كلها في `data/asset_coverage.csv`.


## 5. غير مستخدم

لا يوجد: كل أصل في المكتبة إما له مكان في البيئة أو مسجّل كمؤجّل لمرحلة المباني.
