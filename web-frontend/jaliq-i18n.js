(function (window) {
    const DICTIONARY = {
        ha: {
            "nav.feed": "📰 Labarai",
            "nav.people": "🌍 Mutane & Ƙasashe",
            "nav.matching": "💍 Daidaito",
            "nav.live": "🔴 Fara Live",
            "btn.post": "+ Wallafa",
            "btn.create_post": "Wallafa Yanzu",
            "btn.photo_video": "🖼️ Hoto / Bidiyo",
            "btn.go_live": "🔴 Fara Live Yanzu",
            "btn.view_profile": "👤 Duba Profile Na",
            "btn.find_match": "💍 Nemi Abokin Dacewa",
            "btn.sign_out": "🚪 Fita",
            "btn.continue": "Ci Gaba →",
            "btn.save_changes": "Ajiye Canje-Canje",
            "btn.cash_out": "Cire Kuɗi (Cash-Out)",
            "placeholder.composer": "Mene ne a ranka? Raba rubutu ko hoto...",
            "placeholder.search_user": "Nemi suna, @username, ko ƙasa...",
            "placeholder.search_lang": "Nemi yare (misali Hausa, Larabci, Faransanci, Urdu)...",
            "heading.lang_select": "Zaɓi Harshen Da Kake So",
            "heading.wallet": "Walat & Cire Kuɗi",
            "heading.settings": "Gyara Profile & Saituna",
            "heading.moderation": "Kula Da Tsaron Al'umma",
            "heading.onboarding": "Cika Bayanan Profile",
            "auth.signin": "Shiga",
            "auth.register": "Buɗe Account",
            "auth.device_email": "Ci Gaba Da Email Na Waya",
            "auth.device_email_sub": "Taɓa don shiga kai tsaye da email ɗin wayarka"
        },
        en: {
            "nav.feed": "📰 Feed",
            "nav.people": "🌍 People & Countries",
            "nav.matching": "💍 Matching",
            "nav.live": "🔴 Go Live",
            "btn.post": "+ Post",
            "btn.create_post": "Create Post",
            "btn.photo_video": "🖼️ Photo / Video",
            "btn.go_live": "🔴 Go Live Now",
            "btn.view_profile": "👤 View My Profile",
            "btn.find_match": "💍 Find Compatible Match",
            "btn.sign_out": "🚪 Sign Out",
            "btn.continue": "Continue →",
            "btn.save_changes": "Save Changes",
            "btn.cash_out": "Request Cash-Out",
            "placeholder.composer": "What's on your mind? Share a post or photo...",
            "placeholder.search_user": "Search by name, @username, or country...",
            "placeholder.search_lang": "Search language (e.g. Hausa, Arabic, French, Urdu)...",
            "heading.lang_select": "Select Your Preferred Language",
            "heading.wallet": "Wallet & Cash Out",
            "heading.settings": "Edit Profile & Settings",
            "heading.moderation": "HalalMate • Admin Moderation",
            "heading.onboarding": "Personal Information",
            "auth.signin": "Sign In",
            "auth.register": "Create Account",
            "auth.device_email": "Continue with Device Email",
            "auth.device_email_sub": "Tap to sign in automatically with your phone email"
        },
        ar: {
            "nav.feed": "📰 المنشورات",
            "nav.people": "🌍 الأعضاء والدول",
            "nav.matching": "💍 التوافق",
            "nav.live": "🔴 بث مباشر",
            "btn.post": "+ نشر",
            "btn.create_post": "إنشاء منشور",
            "btn.photo_video": "🖼️ صورة / فيديو",
            "btn.go_live": "🔴 ابدأ البث الآن",
            "btn.view_profile": "👤 عرض ملفي الشخصي",
            "btn.find_match": "💍 ابحث عن شريك مناسب",
            "btn.sign_out": "🚪 تسجيل الخروج",
            "btn.continue": "متابعة ←",
            "btn.save_changes": "حفظ التغييرات",
            "btn.cash_out": "طلب سحب الرصيد",
            "placeholder.composer": "بماذا تفكر؟ شارك منشوراً أو صورة...",
            "placeholder.search_user": "ابحث بالاسم أو @اسم_المستخدم أو الدولة...",
            "placeholder.search_lang": "ابحث عن لغة (مثل العربية، الهوسا، الفرنسية، الأردية)...",
            "heading.lang_select": "اختر لغتك المفضلة",
            "heading.wallet": "المحفظة وسحب الأرباح",
            "heading.settings": "تعديل الملف والإعدادات",
            "heading.moderation": "إدارة السلامة والإشراف",
            "heading.onboarding": "المعلومات الشخصية",
            "auth.signin": "تسجيل الدخول",
            "auth.register": "إنشاء حساب",
            "auth.device_email": "المتابعة بالبريد الإلكتروني للجهاز",
            "auth.device_email_sub": "انقر لتسجيل الدخول تلقائياً ببريد هاتفك"
        },
        fr: {
            "nav.feed": "📰 Fil d'actualité",
            "nav.people": "🌍 Membres & Pays",
            "nav.matching": "💍 Compatibilité",
            "nav.live": "🔴 En Direct",
            "btn.post": "+ Publier",
            "btn.create_post": "Créer un post",
            "btn.photo_video": "🖼️ Photo / Vidéo",
            "btn.go_live": "🔴 Passer en direct",
            "btn.view_profile": "👤 Voir mon profil",
            "btn.find_match": "💍 Trouver un partenaire",
            "btn.sign_out": "🚪 Déconnexion",
            "btn.continue": "Continuer →",
            "btn.save_changes": "Enregistrer",
            "btn.cash_out": "Demander un retrait",
            "placeholder.composer": "À quoi pensez-vous ? Partagez un texte ou une photo...",
            "placeholder.search_user": "Rechercher par nom, @pseudo ou pays...",
            "placeholder.search_lang": "Rechercher une langue (ex. Français, Haoussa, Arabe)...",
            "heading.lang_select": "Choisissez votre langue préférée",
            "heading.wallet": "Portefeuille & Retrait",
            "heading.settings": "Modifier le profil & paramètres",
            "heading.moderation": "Modération de la communauté",
            "heading.onboarding": "Informations personnelles",
            "auth.signin": "Se connecter",
            "auth.register": "Créer un compte",
            "auth.device_email": "Continuer avec l'e-mail de l'appareil",
            "auth.device_email_sub": "Appuyez pour vous connecter automatiquement"
        },
        ur: {
            "nav.feed": "📰 فیڈ",
            "nav.people": "🌍 افراد اور ممالک",
            "nav.matching": "💍 مطابقت",
            "nav.live": "🔴 لائیو",
            "btn.post": "+ پوسٹ",
            "btn.create_post": "پوسٹ بنائیں",
            "btn.photo_video": "🖼️ تصویر / ویڈیو",
            "btn.go_live": "🔴 ابھی لائیو جائیں",
            "btn.view_profile": "👤 میری پروفائل دیکھیں",
            "btn.find_match": "💍 موزوں رشتہ تلاش کریں",
            "btn.sign_out": "🚪 سائن آؤٹ",
            "btn.continue": "جاری رکھیں ←",
            "btn.save_changes": "تبدیلیاں محفوظ کریں",
            "btn.cash_out": "رقم نکلوائیں",
            "placeholder.composer": "آپ کے ذہن میں کیا ہے؟ کچھ شیئر کریں...",
            "placeholder.search_user": "نام، @یوزرنیم یا ملک سے تلاش کریں...",
            "placeholder.search_lang": "زبان تلاش کریں (مثلاً اردو، عربی، ہاؤسا)...",
            "heading.lang_select": "اپنی پسندیدہ زبان منتخب کریں",
            "heading.wallet": "والیٹ اور کیش آؤٹ",
            "heading.settings": "پروفائل اور سیٹنگز",
            "heading.moderation": "کمیونٹی سیفٹی موڈریشن",
            "heading.onboarding": "ذاتی معلومات",
            "auth.signin": "سائن ان",
            "auth.register": "اکاؤنٹ بنائیں",
            "auth.device_email": "ڈیوائس ای میل سے جاری رکھیں",
            "auth.device_email_sub": "فون ای میل سے خودکار سائن ان کریں"
        },
        tr: {
            "nav.feed": "📰 Akış",
            "nav.people": "🌍 Kişiler ve Ülkeler",
            "nav.matching": "💍 Eşleşme",
            "nav.live": "🔴 Canlı Yayın",
            "btn.post": "+ Paylaş",
            "btn.create_post": "Gönderi Oluştur",
            "btn.photo_video": "🖼️ Fotoğraf / Video",
            "btn.go_live": "🔴 Hemen Canlı Yayına Geç",
            "btn.view_profile": "👤 Profilimi Gör",
            "btn.find_match": "💍 Uyumlu Eş Bul",
            "btn.sign_out": "🚪 Çıkış Yap",
            "btn.continue": "Devam Et →",
            "btn.save_changes": "Değişiklikleri Kaydet",
            "btn.cash_out": "Ödeme Talep Et",
            "placeholder.composer": "Aklınızda ne var? Bir paylaşım veya fotoğraf ekleyin...",
            "placeholder.search_user": "İsim, @kullanıcı adı veya ülkeye göre ara...",
            "placeholder.search_lang": "Dil ara (örn. Türkçe, Arapça, İngilizce, Hausa)...",
            "heading.lang_select": "Tercih Ettiğiniz Dili Seçin",
            "heading.wallet": "Cüzdan ve Para Çekme",
            "heading.settings": "Profili ve Ayarları Düzenle",
            "heading.moderation": "Topluluk Moderasyonu",
            "heading.onboarding": "Kişisel Bilgiler",
            "auth.signin": "Giriş Yap",
            "auth.register": "Hesap Oluştur",
            "auth.device_email": "Cihaz E-postasıyla Devam Et",
            "auth.device_email_sub": "Telefon e-postanızla otomatik giriş yapın"
        }
    };

    function resolveLangKey(langLabel) {
        const val = String(langLabel || "ha").trim().toLowerCase();
        if (val === "ha" || val.includes("hausa")) return "ha";
        if (val === "en" || val.includes("english")) return "en";
        if (val === "ar" || val.includes("arabic") || val.includes("عرب")) return "ar";
        if (val === "fr" || val.includes("french") || val.includes("français")) return "fr";
        if (val === "ur" || val.includes("urdu") || val.includes("اردو")) return "ur";
        if (val === "tr" || val.includes("turkish") || val.includes("türkçe")) return "tr";
        return "en";
    }

    function isRtl(langLabel) {
        const key = resolveLangKey(langLabel);
        const raw = String(langLabel || "").toLowerCase();
        return (
            key === "ar" ||
            key === "ur" ||
            raw.includes("persian") ||
            raw.includes("فارسی") ||
            raw.includes("pashto") ||
            raw.includes("پښتو") ||
            raw.includes("kurdish") ||
            raw.includes("کوردی")
        );
    }

    function translateKey(key, langLabel) {
        const active = langLabel || localStorage.getItem("halalmate_language") || "Hausa";
        const langKey = resolveLangKey(active);
        const pack = DICTIONARY[langKey] || DICTIONARY.en;
        return pack[key] || DICTIONARY.en[key] || key;
    }

    function applyPageTranslations(langLabel) {
        const active = langLabel || localStorage.getItem("halalmate_language") || "Hausa";
        const langKey = resolveLangKey(active);
        document.documentElement.lang = langKey;
        document.documentElement.dir = isRtl(active) ? "rtl" : "ltr";

        document.querySelectorAll("[data-i18n]").forEach((el) => {
            const key = el.getAttribute("data-i18n");
            if (key) {
                el.textContent = translateKey(key, active);
            }
        });

        document.querySelectorAll("[data-i18n-placeholder]").forEach((el) => {
            const key = el.getAttribute("data-i18n-placeholder");
            if (key) {
                el.setAttribute("placeholder", translateKey(key, active));
            }
        });
    }

    window.HalalMateI18n = {
        t: translateKey,
        apply: applyPageTranslations,
        isRtl: isRtl,
        resolveKey: resolveLangKey
    };

    document.addEventListener("DOMContentLoaded", () => {
        const saved = localStorage.getItem("halalmate_language") || "Hausa";
        applyPageTranslations(saved);
    });
})(window);