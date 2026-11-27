# TIGER CITY 3D

Mchezo wa kujenga mji wa 3D unaoweza kuendeshwa kwenye Godot 4.4 na kutayarishwa kwa Android. Mradi huu ni msingi unaoweza kuchezwa na kupanuliwa; haujumuishi APK iliyosainiwa, assets za kibiashara, au huduma za mtandaoni.

## Anza kucheza

1. Fungua Godot **4.4**.
2. Chagua **Import** na ufungue `project.godot`.
3. Bonyeza **Run Project**.
4. Gusa aina ya jengo chini, kisha gusa eneo tupu kwenye ramani. Buruta ramani kusogeza kamera; tumia gurudumu la panya kukuza/kupunguza kwenye kompyuta.

## Vilivyopo

- Mji wa 24 × 24 wenye ramani ya 3D inayotengenezwa kwa meshes za Godot (hakuna assets za nje zinazohitajika).
- Nyumba, maduka, viwanda, bustani na barabara; gharama na mapato ya kila siku.
- Idadi ya watu na furaha ya mji, pamoja na kamera ya kugusa/kuburuta na zoom ya desktop.
- Hifadhi na pakia maendeleo kwa `user://tiger_city_save.json` kwenye kifaa.
- `gl_compatibility` kwa uoanifu mpana wa vifaa vya Android.

## Android export

Weka Android export templates na Android SDK/JDK zinazotakiwa na toleo lako la Godot 4.4. Katika **Project → Export**, ongeza preset ya **Android**, kisha tengeneza APK/AAB ya majaribio. Kwa usambazaji wa Play Store, sanidi package name, icon, toleo, permissions zinazohitajika na keystore yako mwenyewe. Usihifadhi keystore au nywila kwenye repo.

## Muundo

- `project.godot` — usanidi wa Godot 4.4.
- `scenes/main.tscn` — scene kuu.
- `scripts/main.gd` — ramani, UI, ujenzi, uchumi, kamera na hifadhi.
