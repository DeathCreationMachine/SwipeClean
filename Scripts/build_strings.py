#!/usr/bin/env python3
"""Write Localizable.xcstrings and InfoPlist.xcstrings for English + Arabic."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STRINGS = {
    "language.system": ("System", "لغة النظام"),
    "language.english": ("English", "English"),
    "language.arabic": ("العربية", "العربية"),
    "appearance.system": ("System", "النظام"),
    "appearance.light": ("Light", "فاتح"),
    "appearance.dark": ("Dark", "داكن"),
    "onboarding.1.title": ("Swipe your camera roll", "مرّر مكتبة صورك"),
    "onboarding.1.body": ("Left deletes, right keeps, up favorites. Every card is a tiny win.", "اليسار للحذف، واليمين للإبقاء، والأعلى للمفضلة. كل بطاقة إنجاز صغير."),
    "onboarding.2.title": ("Month by month", "شهراً بعد شهر"),
    "onboarding.2.body": ("Clear screenshots, memories, and clutter one pile at a time, with streaks and a daily goal.", "رتّب لقطات الشاشة والذكريات والفوضى كومة بعد كومة، مع سلسلة أيام وهدف يومي."),
    "onboarding.3.title": ("Stays on this iPhone", "يبقى على هذا الآيفون"),
    "onboarding.3.body": ("No account. No uploads. Your photos never leave the device.", "بلا حساب وبلا رفع. صورك لا تغادر الجهاز أبداً."),
    "onboarding.permission.title": ("Allow Photos to start", "اسمح بالصور للبدء"),
    "onboarding.permission.body": ("Swipe Clean needs your library to show the next card. Limited access works too — you can add more photos later.", "يحتاج التطبيق إلى مكتبتك لعرض البطاقة التالية. الوصول المحدود يعمل أيضاً، ويمكنك إضافة المزيد لاحقاً."),
    "onboarding.next": ("Continue", "متابعة"),
    "onboarding.allow": ("Allow Photos", "السماح بالصور"),
    "onboarding.later": ("Not now", "ليس الآن"),
    "home.freed": ("Storage freed", "المساحة المحررة"),
    "home.tagline": ("Swipe a pile. Watch the gigabytes drop.", "مرّر كومة وشاهد الجيجابايت تنخفض."),
    "home.streak": ("Streak", "السلسلة"),
    "home.goal": ("Daily goal", "هدف اليوم"),
    "home.level": ("Level", "المستوى"),
    "home.limited.title": ("Limited Photos access", "وصول محدود إلى الصور"),
    "home.limited.body": ("Only the photos you picked are visible. Add more whenever you want.", "تظهر فقط الصور التي اخترتها. أضف المزيد متى شئت."),
    "home.limited.action": ("Choose more photos", "اختيار المزيد من الصور"),
    "home.denied.title": ("Photos access is off", "الوصول إلى الصور متوقف"),
    "home.denied.body": ("Turn Photos on in Settings so Swipe Clean can show your library.", "فعّل الصور من الإعدادات حتى يعرض التطبيق مكتبتك."),
    "home.denied.action": ("Open Settings", "فتح الإعدادات"),
    "home.trash.title": ("Review trash", "مراجعة سلة الحذف"),
    "home.trash.body": ("%d items · %@", "%d عناصر · %@"),
    "home.piles": ("Smart piles", "أكوام ذكية"),
    "home.months": ("Months", "الأشهر"),
    "home.empty": ("No photos yet. Allow access or add photos from the limited picker.", "لا توجد صور بعد. اسمح بالوصول أو أضف صوراً من منتقي الوصول المحدود."),
    "pile.screenshots": ("Screenshots", "لقطات الشاشة"),
    "pile.selfies": ("Selfies", "صور شخصية"),
    "pile.onThisDay": ("On this day", "في مثل هذا اليوم"),
    "pile.random": ("Random mix", "مزيج عشوائي"),
    "pile.duplicates": ("Duplicates", "المكررات"),
    "pile.bigVideos": ("Big videos", "فيديوهات كبيرة"),
    "pro.badge": ("PRO", "برو"),
    "swipe.remaining": ("%d left", "متبقي %d"),
    "swipe.quota": ("%d deletes left today", "متبقي %d حذف اليوم"),
    "swipe.video": ("Video", "فيديو"),
    "swipe.photo": ("Photo", "صورة"),
    "swipe.cardLabel": ("Photo card", "بطاقة صورة"),
    "swipe.delete": ("Delete", "حذف"),
    "swipe.keep": ("Keep", "إبقاء"),
    "swipe.favorite": ("Favorite", "مفضلة"),
    "swipe.undo": ("Undo", "تراجع"),
    "swipe.hint": ("Swipe left to delete, right to keep, up to favorite. Directions stay the same in Arabic.", "اسحب لليسار للحذف، ولليمين للإبقاء، وللأعلى للمفضلة. الاتجاهات ثابتة حتى بالعربية."),
    "swipe.done": ("Pile cleared", "اكتملت الكومة"),
    "swipe.doneBody": ("Nice work. Pick another month or review the trash.", "عمل رائع. اختر شهراً آخر أو راجع سلة الحذف."),
    "swipe.reviewTrashHint": ("Open Review trash on Home to free the space.", "افتح مراجعة سلة الحذف من الرئيسية لتحرير المساحة."),
    "trash.empty": ("Trash is empty", "سلة الحذف فارغة"),
    "trash.title": ("Review trash", "مراجعة سلة الحذف"),
    "trash.summary": ("%d selected · %@", "%d محدد · %@"),
    "trash.systemConfirm": ("iOS will ask you to confirm before anything is deleted.", "سيطلب iOS تأكيدك قبل حذف أي شيء."),
    "trash.delete": ("Delete selected", "حذف المحدد"),
    "trash.restoreSelected": ("Keep selected instead", "الإبقاء على المحدد"),
    "paywall.title": ("Swipe Clean Pro", "سوايب كلين برو"),
    "paywall.reason.default": ("Unlimited deletes, duplicate cleanup, and big-video piles.", "حذف بلا حدود، وتنظيف المكررات، وأكوام الفيديو الكبيرة."),
    "paywall.reason.limit": ("You hit today’s free delete limit. Pro keeps the streak going.", "وصلت إلى حد الحذف المجاني اليوم. برو يبقي السلسلة مستمرة."),
    "paywall.reason.proPile": ("Duplicates and big videos are part of Pro.", "المكررات والفيديوهات الكبيرة جزء من برو."),
    "paywall.perk.unlimited": ("Unlimited deletes every day", "حذف بلا حدود كل يوم"),
    "paywall.perk.duplicates": ("Duplicate and similar photo piles", "أكوام الصور المكررة والمتشابهة"),
    "paywall.perk.videos": ("Find and clear big videos", "اعثر على الفيديوهات الكبيرة ونظّفها"),
    "paywall.perk.privacy": ("Still 100% on-device. No account.", "ما زال كل شيء على الجهاز. بلا حساب."),
    "paywall.weekly": ("Weekly", "أسبوعي"),
    "paywall.yearly": ("Yearly", "سنوي"),
    "paywall.lifetime": ("Lifetime", "مدى الحياة"),
    "paywall.perWeek": ("per week", "في الأسبوع"),
    "paywall.perYear": ("per year", "في السنة"),
    "paywall.once": ("one-time", "مرة واحدة"),
    "paywall.freeTrial": ("Free trial", "تجربة مجانية"),
    "paywall.trialThen": ("Free for %@, then %@ %@", "مجاناً لمدة %@، ثم %@ %@"),
    "paywall.continue": ("Continue", "متابعة"),
    "paywall.restore": ("Restore Purchases", "استعادة المشتريات"),
    "paywall.terms": ("Terms of Use (EULA)", "شروط الاستخدام"),
    "paywall.privacy": ("Privacy Policy", "سياسة الخصوصية"),
    "paywall.unavailable": ("Purchases are not configured yet. Add the RevenueCat public API key, then try again.", "المشتريات غير مهيأة بعد. أضف مفتاح RevenueCat العام ثم أعد المحاولة."),
    "paywall.nothingToRestore": ("No Pro purchase was found for this Apple Account.", "لم يتم العثور على شراء برو لهذا الحساب."),
    "paywall.priceUnavailable": ("Price unavailable", "السعر غير متاح"),
    "paywall.legal": ("Weekly (%@) and yearly (%@) subscriptions renew automatically unless canceled at least 24 hours before the end of the current period. Payment is charged to your Apple Account. Manage or cancel anytime in App Store account settings. Lifetime is a one-time purchase.", "يتجدد الاشتراك الأسبوعي (%@) والسنوي (%@) تلقائياً ما لم يُلغَ قبل 24 ساعة على الأقل من نهاية الفترة الحالية. يتم الخصم من حساب Apple. يمكنك الإدارة أو الإلغاء في أي وقت من إعدادات حساب App Store. مدى الحياة عملية شراء لمرة واحدة."),
    "paywall.thanks": ("You’re Pro. Unlimited cleanup is unlocked.", "أصبحت برو. التنظيف بلا حدود مفتوح الآن."),
    "settings.title": ("Settings", "الإعدادات"),
    "settings.language": ("Language", "اللغة"),
    "settings.language.footer": ("System follows your iPhone language. Close and reopen the app if a screen does not refresh.", "لغة النظام تتبع لغة الآيفون. أغلق التطبيق وافتحه إن لم تتحدث الشاشة."),
    "settings.appearance": ("Appearance", "المظهر"),
    "settings.feel": ("Feel", "الإحساس"),
    "settings.sounds": ("Sounds", "الأصوات"),
    "settings.haptics": ("Haptics", "الاهتزاز"),
    "settings.pro": ("Pro", "برو"),
    "settings.proActive": ("Pro is active", "برو مفعّل"),
    "settings.upgrade": ("Upgrade to Pro", "الترقية إلى برو"),
    "settings.support": ("Support", "الدعم"),
    "settings.feedback": ("Send feedback", "إرسال ملاحظات"),
    "settings.supportPage": ("Support page", "صفحة الدعم"),
    "settings.rate": ("Rate the app", "قيّم التطبيق"),
    "settings.privacyNote": ("Photos stay on this iPhone. Purchases are handled by Apple and RevenueCat.", "تبقى الصور على هذا الآيفون. المشتريات تتم عبر Apple وRevenueCat."),
    "celebrate.levelUp": ("Level up!", "ارتقيت مستوى!"),
    "celebrate.level": ("Level %d", "المستوى %d"),
    "celebrate.goal": ("Daily goal smashed", "أنجزت هدف اليوم"),
    "celebrate.goalBody": ("Come back tomorrow to keep the streak.", "عد غداً للحفاظ على السلسلة."),
    "celebrate.freed": ("Space freed", "تم تحرير مساحة"),
    "common.close": ("Close", "إغلاق"),
    "common.nice": ("Nice", "رائع"),
    "demo.banner": ("Demo library for screenshots and App Review.", "مكتبة تجريبية للقطات الشاشة ومراجعة التطبيق."),
}

INFO = {
    "CFBundleDisplayName": ("Swipe Clean", "Swipe Clean"),
    "NSPhotoLibraryUsageDescription": (
        "Swipe Clean needs access to your photo library so you can review photos on this iPhone. Photos never leave your device.",
        "يحتاج سوايب كلين إلى الوصول إلى مكتبة الصور لمراجعة الصور على هذا الآيفون. الصور لا تغادر جهازك.",
    ),
    "NSPhotoLibraryAddUsageDescription": (
        "Swipe Clean needs permission to update favorites and delete photos you confirm. Changes stay on this iPhone.",
        "يحتاج سوايب كلين إلى إذن لتحديث المفضلة وحذف الصور التي تؤكدها. التغييرات تبقى على هذا الآيفون.",
    ),
}


def catalog(pairs):
    strings = {}
    for key, (en, ar) in pairs.items():
        strings[key] = {
            "extractionState": "manual",
            "localizations": {
                "en": {"stringUnit": {"state": "translated", "value": en}},
                "ar": {"stringUnit": {"state": "translated", "value": ar}},
            },
        }
    return {"sourceLanguage": "en", "strings": strings, "version": "1.0"}


def main():
    resources = ROOT / "SwipeClean" / "Resources"
    resources.mkdir(parents=True, exist_ok=True)
    (resources / "Localizable.xcstrings").write_text(json.dumps(catalog(STRINGS), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    (resources / "InfoPlist.xcstrings").write_text(json.dumps(catalog(INFO), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {len(STRINGS)} UI strings and {len(INFO)} Info.plist strings")


if __name__ == "__main__":
    main()
