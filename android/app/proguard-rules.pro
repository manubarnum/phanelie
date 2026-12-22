# Règles R8 de la version de publication. Le plugin Gradle de Flutter ajoute
# ce fichier (android/app/proguard-rules.pro) à celles du type release.

# ML Kit trouve ses ComponentRegistrar (CommonComponentRegistrar,
# VisionCommonRegistrar, SubjectSegmentationRegistrar) par leur nom, écrit
# dans les meta-data du manifeste, et les crée par réflexion avec leur
# constructeur sans argument. R8 ne voit aucun appel à ce constructeur et le
# retire : dans l'APK de publication, le détourage échouait alors toujours
# (la version de débogage, sans R8, n'avait pas le défaut).
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    void <init>();
}
