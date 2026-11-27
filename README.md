# TIGER CITY 3D

Mchezo wa kujenga mji wa 3D wa Godot 4.4, wenye msingi wa Android. Mradi hutengeneza modeli za low-poly na sauti za asili wakati mchezo unaanza; hauhitaji asset packs za nje.

## Anza kucheza
1. Fungua Godot **4.4**, chagua **Import**, na ufungue `project.godot`.
2. Bonyeza **Run Project**.
3. Chagua nyumba, duka, kiwanda, bustani au barabara, kisha gusa eneo tupu kujenga. Buruta ramani kusogeza kamera.
4. Tumia kitufe **SAUTI: ON/OFF** kuwasha au kuzima muziki/athari za sauti.

## Vipengele na assets
- Mji wa 24 × 24 wenye meshes za nyumba, maduka, viwanda, bustani na barabara zinazotengenezwa kwa Godot.
- Maelezo ya low-poly kama madirisha, paa, alama za duka, njia za bustani na alama za barabarani.
- Muziki wa mandhari wa utulivu, sauti ya kuchagua, kujenga na mapato; WAV hutengenezwa kwa msimbo bila faili za sauti za nje.
- Uchumi wa kila siku, idadi ya watu, furaha, na kuhifadhi/kupakia mji kwenye kifaa.
- Renderer ya `gl_compatibility` kwa uoanifu mpana wa Android.

## Android export
Sakinisha export templates za Godot 4.4 pamoja na Android SDK/JDK zinazotakiwa. Katika **Project → Export**, ongeza preset ya Android na tengeneza APK/AAB. Sanidi package name, icon, toleo na keystore yako mwenyewe kabla ya usambazaji; usiweke keystore au nywila kwenye repo.

## Assets na haki
Muonekano ni original procedural low-poly uliotengenezwa hapa kwa mesh na material za Godot; sauti ni original procedural tones. Hizi si assets za SimCity 6 na hazitumii modeli, muziki, majina ya biashara au faili za EA/Maxis. Kwa art ya ubora wa juu zaidi, unaweza kuleta asset packs ulizo nazo ruhusa ya kuzitumia, ukihifadhi leseni/credits zake.

## Muundo
- `project.godot` — usanidi wa Godot 4.4.
- `scenes/main.tscn` — scene kuu.
- `scripts/main.gd` — jiji, UI, ujenzi, uchumi na kamera.
- `scripts/audio_manager.gd` — ambience na SFX za WAV zinazozalishwa wakati wa mchezo.
