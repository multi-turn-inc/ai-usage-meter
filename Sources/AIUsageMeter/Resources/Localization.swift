import Foundation

enum Language: String, CaseIterable, Codable {
    case english = "en"
    case korean = "ko"
    case japanese = "ja"
    case chinese = "zh"
    case spanish = "es"
    case french = "fr"
    case german = "de"
    case portuguese = "pt"
    case russian = "ru"
    case italian = "it"

    var displayName: String {
        switch self {
        case .english: return "English"
        case .korean: return "한국어"
        case .japanese: return "日本語"
        case .chinese: return "中文"
        case .spanish: return "Español"
        case .french: return "Français"
        case .german: return "Deutsch"
        case .portuguese: return "Português"
        case .russian: return "Русский"
        case .italian: return "Italiano"
        }
    }
}

@Observable
class LocalizationManager {
    static let shared = LocalizationManager()

    var currentLanguage: Language {
        didSet {
            AppDefaults.userDefaults.set(currentLanguage.rawValue, forKey: "appLanguage")
        }
    }

    private init() {
        if let saved = AppDefaults.userDefaults.string(forKey: "appLanguage"),
           let lang = Language(rawValue: saved) {
            self.currentLanguage = lang
        } else {
            self.currentLanguage = .english
        }
    }

    // MARK: - Localized Strings

    var aiUsage: String {
        switch currentLanguage {
        case .english: return "Token Burn"
        case .korean: return "Token Burn"
        case .japanese: return "Token Burn"
        case .chinese: return "Token Burn"
        case .spanish: return "Token Burn"
        case .french: return "Token Burn"
        case .german: return "Token Burn"
        case .portuguese: return "Token Burn"
        case .russian: return "Token Burn"
        case .italian: return "Token Burn"
        }
    }

    var settings: String {
        switch currentLanguage {
        case .english: return "Settings"
        case .korean: return "설정"
        case .japanese: return "設定"
        case .chinese: return "设置"
        case .spanish: return "Ajustes"
        case .french: return "Paramètres"
        case .german: return "Einstellungen"
        case .portuguese: return "Configurações"
        case .russian: return "Настройки"
        case .italian: return "Impostazioni"
        }
    }

    var updating: String {
        switch currentLanguage {
        case .english: return "Updating..."
        case .korean: return "업데이트 중..."
        case .japanese: return "更新中..."
        case .chinese: return "更新中..."
        case .spanish: return "Actualizando..."
        case .french: return "Mise à jour..."
        case .german: return "Aktualisiere..."
        case .portuguese: return "Atualizando..."
        case .russian: return "Обновление..."
        case .italian: return "Aggiornamento..."
        }
    }

    var lastUpdate: String {
        switch currentLanguage {
        case .english: return "Updated"
        case .korean: return "업데이트"
        case .japanese: return "更新"
        case .chinese: return "更新"
        case .spanish: return "Actualizado"
        case .french: return "Mis à jour"
        case .german: return "Aktualisiert"
        case .portuguese: return "Atualizado"
        case .russian: return "Обновлено"
        case .italian: return "Aggiornato"
        }
    }

    var ago: String {
        switch currentLanguage {
        case .english: return "ago"
        case .korean: return "전"
        case .japanese: return "前"
        case .chinese: return "前"
        case .spanish: return "hace"
        case .french: return "il y a"
        case .german: return "vor"
        case .portuguese: return "atrás"
        case .russian: return "назад"
        case .italian: return "fa"
        }
    }

    // Time formatting
    func formatMinutes(_ minutes: Int) -> String {
        switch currentLanguage {
        case .english: return "\(minutes)m"
        case .korean: return "\(minutes)분"
        case .japanese: return "\(minutes)分"
        case .chinese: return "\(minutes)分钟"
        case .spanish: return "\(minutes)min"
        case .french: return "\(minutes)min"
        case .german: return "\(minutes)Min"
        case .portuguese: return "\(minutes)min"
        case .russian: return "\(minutes)мин"
        case .italian: return "\(minutes)min"
        }
    }

    func formatHours(_ hours: Int) -> String {
        switch currentLanguage {
        case .english: return "\(hours)h"
        case .korean: return "\(hours)시간"
        case .japanese: return "\(hours)時間"
        case .chinese: return "\(hours)小时"
        case .spanish: return "\(hours)h"
        case .french: return "\(hours)h"
        case .german: return "\(hours)Std"
        case .portuguese: return "\(hours)h"
        case .russian: return "\(hours)ч"
        case .italian: return "\(hours)h"
        }
    }

    func formatDays(_ days: Int) -> String {
        switch currentLanguage {
        case .english: return "\(days)d"
        case .korean: return "\(days)일"
        case .japanese: return "\(days)日"
        case .chinese: return "\(days)天"
        case .spanish: return "\(days)d"
        case .french: return "\(days)j"
        case .german: return "\(days)T"
        case .portuguese: return "\(days)d"
        case .russian: return "\(days)д"
        case .italian: return "\(days)g"
        }
    }

    func formatHoursMinutes(_ hours: Int, _ minutes: Int) -> String {
        if hours > 0 && minutes > 0 {
            return "\(formatHours(hours)) \(formatMinutes(minutes))"
        } else if hours > 0 {
            return formatHours(hours)
        } else {
            return formatMinutes(minutes)
        }
    }

    func formatDaysHours(_ days: Int, _ hours: Int) -> String {
        if days > 0 && hours > 0 {
            return "\(formatDays(days)) \(formatHours(hours))"
        } else if days > 0 {
            return formatDays(days)
        } else {
            return formatHours(hours)
        }
    }

    // "resets in X time" format
    func formatResetTime(_ text: String) -> String {
        switch currentLanguage {
        case .english: return "resets in \(text)"
        case .korean: return "\(text) 후 재설정"
        case .japanese: return "\(text)後にリセット"
        case .chinese: return "\(text)后重置"
        case .spanish: return "reinicia en \(text)"
        case .french: return "réinitialise dans \(text)"
        case .german: return "Reset in \(text)"
        case .portuguese: return "reinicia em \(text)"
        case .russian: return "сброс через \(text)"
        case .italian: return "reset tra \(text)"
        }
    }

    // Settings labels
    var language: String {
        switch currentLanguage {
        case .english: return "Language"
        case .korean: return "언어"
        case .japanese: return "言語"
        case .chinese: return "语言"
        case .spanish: return "Idioma"
        case .french: return "Langue"
        case .german: return "Sprache"
        case .portuguese: return "Idioma"
        case .russian: return "Язык"
        case .italian: return "Lingua"
        }
    }

    var refreshInterval: String {
        switch currentLanguage {
        case .english: return "Refresh Interval"
        case .korean: return "새로고침 간격"
        case .japanese: return "更新間隔"
        case .chinese: return "刷新间隔"
        case .spanish: return "Intervalo de actualización"
        case .french: return "Intervalle de rafraîchissement"
        case .german: return "Aktualisierungsintervall"
        case .portuguese: return "Intervalo de atualização"
        case .russian: return "Интервал обновления"
        case .italian: return "Intervallo di aggiornamento"
        }
    }

    var theme: String {
        switch currentLanguage {
        case .english: return "Theme"
        case .korean: return "테마"
        case .japanese: return "テーマ"
        case .chinese: return "主题"
        case .spanish: return "Tema"
        case .french: return "Thème"
        case .german: return "Thema"
        case .portuguese: return "Tema"
        case .russian: return "Тема"
        case .italian: return "Tema"
        }
    }

    var launchAtLogin: String {
        switch currentLanguage {
        case .english: return "Launch at Login"
        case .korean: return "로그인 시 실행"
        case .japanese: return "ログイン時に起動"
        case .chinese: return "登录时启动"
        case .spanish: return "Iniciar al iniciar sesión"
        case .french: return "Lancer au démarrage"
        case .german: return "Bei Anmeldung starten"
        case .portuguese: return "Iniciar no login"
        case .russian: return "Запускать при входе"
        case .italian: return "Avvia al login"
        }
    }

    var services: String {
        switch currentLanguage {
        case .english: return "Services"
        case .korean: return "서비스"
        case .japanese: return "サービス"
        case .chinese: return "服务"
        case .spanish: return "Servicios"
        case .french: return "Services"
        case .german: return "Dienste"
        case .portuguese: return "Serviços"
        case .russian: return "Сервисы"
        case .italian: return "Servizi"
        }
    }

    var general: String {
        switch currentLanguage {
        case .english: return "General"
        case .korean: return "일반"
        case .japanese: return "一般"
        case .chinese: return "通用"
        case .spanish: return "General"
        case .french: return "Général"
        case .german: return "Allgemein"
        case .portuguese: return "Geral"
        case .russian: return "Общие"
        case .italian: return "Generale"
        }
    }

    var activityDetection: String {
        switch currentLanguage {
        case .english: return "Activity detection"
        case .korean: return "사용 감지"
        case .japanese: return "アクティビティ検出"
        case .chinese: return "活动检测"
        case .spanish: return "Detección de actividad"
        case .french: return "Détection d'activité"
        case .german: return "Aktivitätserkennung"
        case .portuguese: return "Detecção de atividade"
        case .russian: return "Обнаружение активности"
        case .italian: return "Rilevamento attività"
        }
    }

    var enabled: String {
        switch currentLanguage {
        case .english: return "Enabled"
        case .korean: return "활성화"
        case .japanese: return "有効"
        case .chinese: return "已启用"
        case .spanish: return "Habilitado"
        case .french: return "Activé"
        case .german: return "Aktiviert"
        case .portuguese: return "Ativado"
        case .russian: return "Включено"
        case .italian: return "Attivato"
        }
    }

    var minutes: String {
        switch currentLanguage {
        case .english: return "minutes"
        case .korean: return "분"
        case .japanese: return "分"
        case .chinese: return "分钟"
        case .spanish: return "minutos"
        case .french: return "minutes"
        case .german: return "Minuten"
        case .portuguese: return "minutos"
        case .russian: return "минут"
        case .italian: return "minuti"
        }
    }

    var usageHistory: String {
        switch currentLanguage {
        case .english: return "Usage History"
        case .korean: return "사용량 기록"
        case .japanese: return "使用履歴"
        case .chinese: return "使用记录"
        case .spanish: return "Historial de uso"
        case .french: return "Historique"
        case .german: return "Nutzungsverlauf"
        case .portuguese: return "Histórico"
        case .russian: return "История"
        case .italian: return "Cronologia"
        }
    }

    var resetOnUse: String {
        switch currentLanguage {
        case .english: return "resets 5h after use"
        case .korean: return "사용 시 5시간 후 재설정"
        case .japanese: return "使用後5時間でリセット"
        case .chinese: return "使用后5小时重置"
        case .spanish: return "reinicia 5h después de usar"
        case .french: return "réinitialise 5h après utilisation"
        case .german: return "Reset 5h nach Nutzung"
        case .portuguese: return "reinicia 5h após uso"
        case .russian: return "сброс через 5ч после использования"
        case .italian: return "reset 5h dopo l'uso"
        }
    }

    var hours24: String {
        switch currentLanguage {
        case .english: return "24h"
        case .korean: return "24시간"
        case .japanese: return "24時間"
        case .chinese: return "24小时"
        case .spanish: return "24h"
        case .french: return "24h"
        case .german: return "24h"
        case .portuguese: return "24h"
        case .russian: return "24ч"
        case .italian: return "24h"
        }
    }

    var days7: String {
        switch currentLanguage {
        case .english: return "7d"
        case .korean: return "7일"
        case .japanese: return "7日"
        case .chinese: return "7天"
        case .spanish: return "7d"
        case .french: return "7j"
        case .german: return "7T"
        case .portuguese: return "7d"
        case .russian: return "7д"
        case .italian: return "7g"
        }
    }

    var update: String {
        switch currentLanguage {
        case .english: return "Update"
        case .korean: return "업데이트"
        case .japanese: return "アップデート"
        case .chinese: return "更新"
        case .spanish: return "Actualización"
        case .french: return "Mise à jour"
        case .german: return "Aktualisierung"
        case .portuguese: return "Atualização"
        case .russian: return "Обновление"
        case .italian: return "Aggiornamento"
        }
    }

    var available: String {
        switch currentLanguage {
        case .english: return "available"
        case .korean: return "사용 가능"
        case .japanese: return "利用可能"
        case .chinese: return "可用"
        case .spanish: return "disponible"
        case .french: return "disponible"
        case .german: return "verfügbar"
        case .portuguese: return "disponível"
        case .russian: return "доступно"
        case .italian: return "disponibile"
        }
    }

    var checking: String {
        switch currentLanguage {
        case .english: return "Checking..."
        case .korean: return "확인 중..."
        case .japanese: return "確認中..."
        case .chinese: return "检查中..."
        case .spanish: return "Comprobando..."
        case .french: return "Vérification..."
        case .german: return "Prüfen..."
        case .portuguese: return "Verificando..."
        case .russian: return "Проверка..."
        case .italian: return "Verifica..."
        }
    }

    var updateNow: String {
        switch currentLanguage {
        case .english: return "Update"
        case .korean: return "업데이트"
        case .japanese: return "更新"
        case .chinese: return "更新"
        case .spanish: return "Actualizar"
        case .french: return "Mettre à jour"
        case .german: return "Aktualisieren"
        case .portuguese: return "Atualizar"
        case .russian: return "Обновить"
        case .italian: return "Aggiorna"
        }
    }

    var checkUpdate: String {
        switch currentLanguage {
        case .english: return "Check"
        case .korean: return "확인"
        case .japanese: return "確認"
        case .chinese: return "检查"
        case .spanish: return "Comprobar"
        case .french: return "Vérifier"
        case .german: return "Prüfen"
        case .portuguese: return "Verificar"
        case .russian: return "Проверить"
        case .italian: return "Verifica"
        }
    }

    // Menu bar legend onboarding
    var menuBarLegendTitle: String {
        switch currentLanguage {
        case .english: return "Menu bar meter"
        case .korean: return "메뉴바 표시"
        case .japanese: return "メニューバー表示"
        case .chinese: return "菜单栏指示"
        case .spanish: return "Indicador en la barra de menús"
        case .french: return "Indicateur de la barre de menus"
        case .german: return "Menüleisten-Anzeige"
        case .portuguese: return "Indicador na barra de menus"
        case .russian: return "Индикатор в строке меню"
        case .italian: return "Indicatore nella barra dei menu"
        }
    }

    var menuBarLegendDescription: String {
        switch currentLanguage {
        case .english: return "Columns show 5h remaining, height shows 7d. A single level means 7d only. Stripes mean unavailable."
        case .korean: return "가로로 채운 칸 수는 5시간 잔량, 높이는 7일 잔량이에요. 7일 한도만 있으면 칸을 나누지 않고 높이만 보여줘요. 사선은 조회할 수 없다는 뜻이에요."
        case .japanese: return "横の目盛りは5時間、高さは7日の残量です。7日のみなら高さだけを表示します。斜線は未取得です。"
        case .chinese: return "横向格数表示5小时剩余额度，高度表示7天剩余额度。仅有7天额度时只显示高度。斜线表示暂无数据。"
        case .spanish: return "El ancho indica el saldo de 5 h y la altura el de 7 días. Sin divisiones, solo se muestra la altura de 7 días. Rayas: sin datos."
        case .french: return "La largeur indique le solde sur 5 h, la hauteur sur 7 j. Sans colonnes, seule la hauteur sur 7 j est indiquée. Hachures : données indisponibles."
        case .german: return "Die Breite zeigt den Rest für 5 Std., die Höhe für 7 Tage. Ohne Spalten gilt nur die Höhe für 7 Tage. Schraffur: keine Daten."
        case .portuguese: return "A largura indica o saldo de 5 h e a altura o de 7 dias. Sem divisões, aparece só a altura de 7 dias. Hachuras: sem dados."
        case .russian: return "Ширина показывает остаток за 5 ч, высота за 7 дней. Если есть только недельный лимит, показывается высота без делений. Штриховка: нет данных."
        case .italian: return "La larghezza indica il residuo su 5 ore, l’altezza su 7 giorni. Senza colonne conta solo l’altezza su 7 giorni. Tratteggio: dati non disponibili."
        }
    }

    var menuBarLegendQuickTip: String {
        switch currentLanguage {
        case .english: return "Width: 5h · Height: 7d · No columns: 7d only"
        case .korean: return "가로 5시간 · 높이 7일. 7일만 있으면 높이만 표시해요."
        case .japanese: return "横は5時間、高さは7日。目盛りなしは7日のみ。"
        case .chinese: return "横向5小时，高度7天。不分格时仅显示7天。"
        case .spanish: return "Ancho: 5 h · Altura: 7 días · Sin divisiones: solo 7 días"
        case .french: return "Largeur : 5 h · Hauteur : 7 j · Sans colonnes : 7 j seuls"
        case .german: return "Breite: 5 Std. · Höhe: 7 Tage · Ohne Spalten: nur 7 Tage"
        case .portuguese: return "Largura: 5 h · Altura: 7 dias · Sem divisões: só 7 dias"
        case .russian: return "Ширина: 5 ч · Высота: 7 дней · Без делений: только 7 дней"
        case .italian: return "Larghezza: 5 ore · Altezza: 7 giorni · Senza colonne: solo 7 giorni"
        }
    }

    var menuBarLegendHorizontal: String {
        switch currentLanguage {
        case .english: return "5h left"
        case .korean: return "5h 남음"
        case .japanese: return "5h 残り"
        case .chinese: return "剩余 5h"
        case .spanish: return "Quedan 5 h"
        case .french: return "Reste 5 h"
        case .german: return "5 Std. übrig"
        case .portuguese: return "Restam 5 h"
        case .russian: return "Осталось 5 ч"
        case .italian: return "5 h rimaste"
        }
    }

    var menuBarLegendVertical: String {
        switch currentLanguage {
        case .english: return "7d left"
        case .korean: return "7d 남음"
        case .japanese: return "7d 残り"
        case .chinese: return "剩余 7d"
        case .spanish: return "Quedan 7 d"
        case .french: return "Reste 7 j"
        case .german: return "7 Tage übrig"
        case .portuguese: return "Restam 7 d"
        case .russian: return "Осталось 7 д"
        case .italian: return "7 gg rimasti"
        }
    }

    var menuBarLegendGotIt: String {
        switch currentLanguage {
        case .english: return "Got it"
        case .korean: return "알겠어요"
        case .japanese: return "OK"
        case .chinese: return "知道了"
        case .spanish: return "Entendido"
        case .french: return "Compris"
        case .german: return "Verstanden"
        case .portuguese: return "Entendi"
        case .russian: return "Понятно"
        case .italian: return "Capito"
        }
    }

    var support: String {
        switch currentLanguage {
        case .english: return "Support"
        case .korean: return "지원"
        case .japanese: return "サポート"
        case .chinese: return "支持"
        case .spanish: return "Soporte"
        case .french: return "Support"
        case .german: return "Support"
        case .portuguese: return "Suporte"
        case .russian: return "Поддержка"
        case .italian: return "Supporto"
        }
    }

    var bugReport: String {
        switch currentLanguage {
        case .english: return "Bug Report"
        case .korean: return "버그 리포트"
        case .japanese: return "バグ報告"
        case .chinese: return "反馈问题"
        case .spanish: return "Reportar error"
        case .french: return "Signaler un bug"
        case .german: return "Fehler melden"
        case .portuguese: return "Reportar bug"
        case .russian: return "Сообщить об ошибке"
        case .italian: return "Segnala bug"
        }
    }

    var bugReportPlaceholder: String {
        switch currentLanguage {
        case .english: return "Describe the issue..."
        case .korean: return "어떤 문제가 있나요?"
        case .japanese: return "問題を説明してください..."
        case .chinese: return "请描述问题..."
        case .spanish: return "Describe el problema..."
        case .french: return "Décrivez le problème..."
        case .german: return "Beschreiben Sie das Problem..."
        case .portuguese: return "Descreva o problema..."
        case .russian: return "Опишите проблему..."
        case .italian: return "Descrivi il problema..."
        }
    }

    var bugReportSent: String {
        switch currentLanguage {
        case .english: return "Thank you for your feedback!"
        case .korean: return "소중한 의견 감사합니다!"
        case .japanese: return "フィードバックありがとうございます！"
        case .chinese: return "感谢您的反馈！"
        case .spanish: return "¡Gracias por tu opinión!"
        case .french: return "Merci pour votre retour !"
        case .german: return "Danke für Ihr Feedback!"
        case .portuguese: return "Obrigado pelo feedback!"
        case .russian: return "Спасибо за отзыв!"
        case .italian: return "Grazie per il feedback!"
        }
    }

    var send: String {
        switch currentLanguage {
        case .english: return "Send"
        case .korean: return "보내기"
        case .japanese: return "送信"
        case .chinese: return "发送"
        case .spanish: return "Enviar"
        case .french: return "Envoyer"
        case .german: return "Senden"
        case .portuguese: return "Enviar"
        case .russian: return "Отправить"
        case .italian: return "Invia"
        }
    }

    var donate: String {
        switch currentLanguage {
        case .english: return "Donate"
        case .korean: return "후원하기"
        case .japanese: return "寄付"
        case .chinese: return "捐赠"
        case .spanish: return "Donar"
        case .french: return "Faire un don"
        case .german: return "Spenden"
        case .portuguese: return "Doar"
        case .russian: return "Пожертвовать"
        case .italian: return "Dona"
        }
    }

    var starOnGitHub: String {
        switch currentLanguage {
        case .english: return "Star on GitHub"
        case .korean: return "GitHub에서 Star 주기"
        case .japanese: return "GitHubでスターを付ける"
        case .chinese: return "在 GitHub 上加星"
        case .spanish: return "Dar estrella en GitHub"
        case .french: return "Mettre une étoile sur GitHub"
        case .german: return "Auf GitHub mit Stern markieren"
        case .portuguese: return "Dar uma estrela no GitHub"
        case .russian: return "Поставить звезду на GitHub"
        case .italian: return "Metti una stella su GitHub"
        }
    }

    var newVersion: String {
        switch currentLanguage {
        case .english: return "New version"
        case .korean: return "새 버전"
        case .japanese: return "新しいバージョン"
        case .chinese: return "新版本"
        case .spanish: return "Nueva versión"
        case .french: return "Nouvelle version"
        case .german: return "Neue Version"
        case .portuguese: return "Nova versão"
        case .russian: return "Новая версия"
        case .italian: return "Nuova versione"
        }
    }

    var lastUpdated: String {
        switch currentLanguage {
        case .english: return "Last updated"
        case .korean: return "마지막 업데이트"
        case .japanese: return "最終更新"
        case .chinese: return "上次更新"
        case .spanish: return "Última actualización"
        case .french: return "Dernière mise à jour"
        case .german: return "Zuletzt aktualisiert"
        case .portuguese: return "Última atualização"
        case .russian: return "Последнее обновление"
        case .italian: return "Ultimo aggiornamento"
        }
    }

    var dataStale: String {
        switch currentLanguage {
        case .english: return "Data may be outdated"
        case .korean: return "데이터가 오래되었을 수 있습니다"
        case .japanese: return "データが古い可能性があります"
        case .chinese: return "数据可能已过时"
        case .spanish: return "Los datos pueden estar desactualizados"
        case .french: return "Les données peuvent être obsolètes"
        case .german: return "Daten könnten veraltet sein"
        case .portuguese: return "Os dados podem estar desatualizados"
        case .russian: return "Данные могут быть устаревшими"
        case .italian: return "I dati potrebbero essere obsoleti"
        }
    }

    var tabUsage: String {
        switch currentLanguage {
        case .english: return "Usage"
        case .korean: return "사용량"
        case .japanese: return "使用量"
        case .chinese: return "用量"
        case .spanish: return "Uso"
        case .french: return "Usage"
        case .german: return "Nutzung"
        case .portuguese: return "Uso"
        case .russian: return "Использование"
        case .italian: return "Utilizzo"
        }
    }

    var tabLoad: String {
        switch currentLanguage {
        case .english: return "Load"
        case .korean: return "부하"
        case .japanese: return "負荷"
        case .chinese: return "负载"
        case .spanish: return "Carga"
        case .french: return "Charge"
        case .german: return "Last"
        case .portuguese: return "Carga"
        case .russian: return "Нагрузка"
        case .italian: return "Carico"
        }
    }









    var accounts: String {
        switch currentLanguage {
        case .english: return "Accounts"
        case .korean: return "계정"
        case .japanese: return "アカウント"
        case .chinese: return "账户"
        case .spanish: return "Cuentas"
        case .french: return "Comptes"
        case .german: return "Konten"
        case .portuguese: return "Contas"
        case .russian: return "Аккаунты"
        case .italian: return "Account"
        }
    }

    var addAccount: String {
        switch currentLanguage {
        case .english: return "add"
        case .korean: return "추가"
        case .japanese: return "追加"
        case .chinese: return "添加"
        case .spanish: return "añadir"
        case .french: return "ajouter"
        case .german: return "hinzufügen"
        case .portuguese: return "adicionar"
        case .russian: return "добавить"
        case .italian: return "aggiungi"
        }
    }

    var dismissAccount: String {
        switch currentLanguage {
        case .english: return "Remove from the list"
        case .korean: return "목록에서 제거"
        case .japanese: return "リストから削除"
        case .chinese: return "从列表中移除"
        case .spanish: return "Quitar de la lista"
        case .french: return "Retirer de la liste"
        case .german: return "Aus der Liste entfernen"
        case .portuguese: return "Remover da lista"
        case .russian: return "Убрать из списка"
        case .italian: return "Rimuovi dall'elenco"
        }
    }

    var restoreRemoved: String {
        switch currentLanguage {
        case .english: return "Restore removed accounts"
        case .korean: return "제거한 계정 되돌리기"
        case .japanese: return "削除したアカウントを戻す"
        case .chinese: return "恢复已移除的账户"
        case .spanish: return "Restaurar cuentas quitadas"
        case .french: return "Restaurer les comptes retirés"
        case .german: return "Entfernte Konten wiederherstellen"
        case .portuguese: return "Restaurar contas removidas"
        case .russian: return "Вернуть удалённые аккаунты"
        case .italian: return "Ripristina account rimossi"
        }
    }

    var removeAccount: String {
        switch currentLanguage {
        case .english: return "Remove this account"
        case .korean: return "이 계정 삭제"
        case .japanese: return "このアカウントを削除"
        case .chinese: return "删除此账户"
        case .spanish: return "Eliminar esta cuenta"
        case .french: return "Supprimer ce compte"
        case .german: return "Dieses Konto entfernen"
        case .portuguese: return "Remover esta conta"
        case .russian: return "Удалить этот аккаунт"
        case .italian: return "Rimuovi questo account"
        }
    }

    var noAccountsFound: String {
        switch currentLanguage {
        case .english: return "No logins found. Add one below."
        case .korean: return "로그인된 계정이 없습니다. 아래에서 추가하세요."
        case .japanese: return "ログイン済みアカウントがありません。下から追加してください。"
        case .chinese: return "未找到登录账户。请在下方添加。"
        case .spanish: return "No se encontraron sesiones. Añade una abajo."
        case .french: return "Aucune connexion trouvée. Ajoutez-en une ci-dessous."
        case .german: return "Keine Anmeldungen gefunden. Unten eine hinzufügen."
        case .portuguese: return "Nenhum login encontrado. Adicione um abaixo."
        case .russian: return "Входы не найдены. Добавьте ниже."
        case .italian: return "Nessun accesso trovato. Aggiungine uno sotto."
        }
    }


    var save: String {
        switch currentLanguage {
        case .english: return "Save"
        case .korean: return "저장"
        case .japanese: return "保存"
        case .chinese: return "保存"
        case .spanish: return "Guardar"
        case .french: return "Enregistrer"
        case .german: return "Speichern"
        case .portuguese: return "Salvar"
        case .russian: return "Сохранить"
        case .italian: return "Salva"
        }
    }






    var diagnoseNow: String {
        switch currentLanguage {
        case .english: return "Diagnose now"
        case .korean: return "지금 진단"
        case .japanese: return "今すぐ診断"
        case .chinese: return "立即诊断"
        case .spanish: return "Diagnosticar ahora"
        case .french: return "Diagnostiquer"
        case .german: return "Jetzt diagnostizieren"
        case .portuguese: return "Diagnosticar agora"
        case .russian: return "Диагностировать"
        case .italian: return "Diagnostica ora"
        }
    }

    var thermalNominal: String {
        switch currentLanguage {
        case .english: return "Normal"
        case .korean: return "정상"
        case .japanese: return "正常"
        case .chinese: return "正常"
        case .spanish: return "Normal"
        case .french: return "Normal"
        case .german: return "Normal"
        case .portuguese: return "Normal"
        case .russian: return "Норма"
        case .italian: return "Normale"
        }
    }

    var thermalFair: String {
        switch currentLanguage {
        case .english: return "Warm"
        case .korean: return "약간 따뜻함"
        case .japanese: return "やや高温"
        case .chinese: return "偏热"
        case .spanish: return "Templado"
        case .french: return "Tiède"
        case .german: return "Warm"
        case .portuguese: return "Morno"
        case .russian: return "Тёплый"
        case .italian: return "Tiepido"
        }
    }

    var thermalSerious: String {
        switch currentLanguage {
        case .english: return "Hot"
        case .korean: return "뜨거움"
        case .japanese: return "高温"
        case .chinese: return "过热"
        case .spanish: return "Caliente"
        case .french: return "Chaud"
        case .german: return "Heiß"
        case .portuguese: return "Quente"
        case .russian: return "Горячо"
        case .italian: return "Caldo"
        }
    }

    var thermalCritical: String {
        switch currentLanguage {
        case .english: return "Critical"
        case .korean: return "매우 뜨거움"
        case .japanese: return "危険な高温"
        case .chinese: return "严重过热"
        case .spanish: return "Crítico"
        case .french: return "Critique"
        case .german: return "Kritisch"
        case .portuguese: return "Crítico"
        case .russian: return "Критично"
        case .italian: return "Critico"
        }
    }

    var includeDiagnostics: String {
        switch currentLanguage {
        case .english: return "Include diagnostics"
        case .korean: return "진단 정보 포함"
        case .japanese: return "診断情報を含める"
        case .chinese: return "包含诊断信息"
        case .spanish: return "Incluir diagnósticos"
        case .french: return "Inclure les diagnostics"
        case .german: return "Diagnosedaten einschließen"
        case .portuguese: return "Incluir diagnósticos"
        case .russian: return "Включить диагностику"
        case .italian: return "Includi diagnostica"
        }
    }

    var viewDiagnostics: String {
        switch currentLanguage {
        case .english: return "View included data"
        case .korean: return "포함될 정보 보기"
        case .japanese: return "含まれるデータを確認"
        case .chinese: return "查看包含的数据"
        case .spanish: return "Ver datos incluidos"
        case .french: return "Voir les données incluses"
        case .german: return "Enthaltene Daten anzeigen"
        case .portuguese: return "Ver dados incluídos"
        case .russian: return "Просмотреть данные"
        case .italian: return "Visualizza dati inclusi"
        }
    }




}

// Global accessor
let L = LocalizationManager.shared
