import Domain
import Testing

struct LanguageTests {
    @Test(arguments: [
        (["hi-IN", "en-IN"], AppLanguage.hindi), (["en-IN", "hi-IN"], .english), (["hi"], .hindi),
        // Neither is one of ours, so the next wish counts, and English when there is none.
        (["fr-FR", "hi-IN"], .hindi), (["fr-FR"], .english), ([], .english),
    ]) func theFirstLanguageTheAppHas(wanted: [String], spoken: AppLanguage) {
        #expect(AppLanguage(for: wanted) == spoken)
    }
}
