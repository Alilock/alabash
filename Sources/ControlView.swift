import SwiftUI

struct ControlView: View {
    @ObservedObject var guardApp: GuardApp
    @State private var settings = false
    @State private var section = 0
    @State private var step = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            if !guardApp.welcomed {
                welcome
            } else if settings {
                preferences
            } else {
                menu
            }
            if let error = guardApp.error {
                Text(error).font(.callout).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
        }
        .disabled(guardApp.configuring)
        .toggleStyle(.switch).tint(mint).padding(18).frame(width: 346)
        .background(ink).preferredColorScheme(.dark)
    }

    private var mascot: some View {
        DogStage(mode: .secured).frame(height: 142)
            .background(RadialGradient(colors: [mint.opacity(0.22), .clear], center: .center,
                                       startRadius: 2, endRadius: 135))
            .allowsHitTesting(false)
    }

    private var welcome: some View {
        VStack(spacing: 13) {
            mascot
            Text(step == 0 ? tr("Meet Alabaş", "Alabaşla tanış ol") :
                 step == 1 ? tr("Choose your setup", "Rejimini seç") : tr("Try it out", "Sınaq vaxtıdır"))
                .font(.title.bold())
            if step == 0 {
                hint(tr("A playful guard for short breaks. The overlay can be quit. Lock your Mac for real security.",
                        "Qısa fasilələr üçün əyləncəli keşikçi. Örtüyü məcburi bağlamaq olar. Təhlükəsizlik üçün Mac-i kilidlə."))
                primary(tr("Get started", "Başla")) { step = 1 }
            } else if step == 1 {
                hint(guardApp.cameraNote ?? tr("Camera optional. Your face profile stays in Keychain on this Mac.",
                                              "Kamera könüllüdür. Üz profilin bu Mac-in Keychain yaddaşında qalır."))
                if guardApp.owner == nil {
                    primary(tr("Continue without camera","Kamerasız davam et")) { step = 2 }
                    Button(tr("Set up face recognition","Üzümü tanıt")) { guardApp.configureFace() }
                } else {
                    primary(tr("Continue","Davam et")) { step = 2 }
                }
            } else {
                hint(tr("Preview the dog without blocking input. Start in Manual and change modes in the paw menu.",
                        "Alabaşı ekranı bağlamadan sına. Əvvəlcə əl ilə idarə et. Rejimi pəncə menyusundan dəyişə bilərsən."))
                primary(tr("Preview","Önizləmə")) { guardApp.welcomed = true; guardApp.preview() }
                Button(tr("Finish","Bitir")) { guardApp.welcomed = true }
            }
        }.multilineTextAlignment(.center)
    }

    private var menu: some View {
        Group {
            HStack {
                Image(systemName:"pawprint.fill").foregroundStyle(mint)
                Text("Alabaş").font(.system(size: 20, weight: .bold, design: .rounded))
                Spacer()
                Button(action:{ guardApp.preview() }) { Image(systemName:"eye") }
                    .help(tr("Preview and test sound","Önizləmə və səs sınağı"))
                Button { settings = true } label: { Image(systemName:"gearshape") }
                    .help(tr("Settings","Ayarlar"))
            }.buttonStyle(.plain).font(.title3)
            mascot
            if let end = guardApp.pausedUntil {
                HStack {
                    Text(tr("Paused until ","Fasilə bitir ") + end.formatted(date:.omitted,time:.shortened))
                    Spacer()
                    Button(tr("Resume","Davam et")) { guardApp.pause(minutes:0) }
                }.foregroundStyle(.orange)
            } else {
                HStack {
                    Circle().fill(guardApp.automatic ? mint : .gray).frame(width:7,height:7)
                    Text(guardApp.automatic ? tr("Automatic","Avtomatik") + " · \(guardApp.delay) " + tr("sec","san.") : tr("Manual only","Yalnız əl ilə"))
                    Spacer()
                    if guardApp.automatic {
                        Menu(tr("Pause","Fasilə")) {
                            ForEach([5,15,30],id:\.self) { n in
                                Button("\(n) " + tr("minutes","dəqiqə")) { guardApp.pause(minutes:n) }
                            }
                        }.fixedSize()
                    }
                }
            }
            Picker(tr("Mode","Rejim"),selection:$guardApp.guardMode) {
                ForEach(GuardMode.allCases,id:\.self) { Text($0.title).tag($0) }
            }.pickerStyle(.segmented).labelsHidden()
            hint(guardApp.guardMode.detail)
            primary(tr("Cover now","İndi ekranı ört"),symbol:"shield.fill") { guardApp.cover() }
            if let note = guardApp.cameraNote { hint(note) }
            HStack {
                Button {
                    guardApp.sound.toggle()
                } label: {
                    Label(guardApp.sound ? tr("Bark on","Hürmə aktivdir") : tr("Silent","Səssiz"),
                          systemImage:guardApp.sound ? "speaker.wave.2":"speaker.slash")
                }
                Spacer()
                updateLink
                Spacer()
                Button(tr("Quit","Çıx")) { NSApp.terminate(nil) }
            }.buttonStyle(.plain).font(.callout).foregroundStyle(.secondary)
        }
    }

    private var preferences: some View {
        Group {
            HStack {
                Button { settings = false } label: { Image(systemName:"chevron.left") }
                    .help(tr("Back","Geri"))
                Text(tr("Settings","Ayarlar")).font(.headline)
                Spacer()
                Button(tr("Done","Hazırdır")) { settings = false }
            }.buttonStyle(.plain)
            Picker(tr("Section","Bölmə"),selection:$section) {
                Text(tr("General","Ümumi")).tag(0)
                Text(tr("Camera","Kamera")).tag(1)
                Text(tr("About","Haqqında")).tag(2)
            }.pickerStyle(.segmented).labelsHidden()
            switch section {
            case 0:
                Picker(tr("Idle time","Gözləmə vaxtı"),selection:$guardApp.delay) {
                    ForEach([10,20,30,60],id:\.self) { n in Text("\(n) " + tr("sec","san.")).tag(n) }
                }
                setting(tr("Bark on contact","Toxunanda hür"),$guardApp.sound)
                Text(tr("Alert message","Xəbərdarlıq mesajı")).font(.headline)
                Picker(tr("Message","Mesaj"),selection:$guardApp.greeting) {
                    ForEach(Greeting.allCases,id:\.self) { Text($0.text).tag($0) }
                }.labelsHidden().frame(maxWidth:.infinity)
                if guardApp.greeting == .custom {
                    TextField(tr("Up to 70 characters","Ən çox 70 işarə"),text:$guardApp.customGreeting)
                        .onChange(of:guardApp.customGreeting) { _,value in
                            if value.count > 70 { guardApp.customGreeting = String(value.prefix(70)) }
                        }
                }
                Button(tr("Preview alert","Xəbərdarlığı sına")) { guardApp.preview(alert:true) }
                Divider()
                setting(tr("Cover with ⌃⌥⌘G","⌃⌥⌘G ilə ört"),Binding(get:{guardApp.hotkey},set:guardApp.setShortcut))
                setting(tr("Keep awake for 15 min","15 dəqiqə oyaq saxla"),$guardApp.awake)
                setting(tr("Launch at login","Girişdə başlat"),Binding(get:{guardApp.login},set:guardApp.setLogin))
            case 1:
                hint(tr("Frames stay on this Mac. Only a numeric profile is saved in Keychain.",
                        "Görüntü Mac-dən kənara çıxmır. Yalnız rəqəmsal profil Keychain-də saxlanır."))
                if guardApp.owner != nil {
                    setting(tr("Recognize me","Üzümü tanı"), Binding(get:{guardApp.useCamera},set:guardApp.setCamera))
                    if guardApp.useCamera {
                        setting(tr("Open on match","Məni tanıyanda aç"),$guardApp.autoOpen)
                        hint(tr("Only in On contact mode. A photo or video could match. A closed gate always requires macOS authentication.",
                                "Yalnız ilk toxunuşda işləyir. Foto və ya video uyğun gələ bilər. Bağlı qapı macOS təsdiqi tələb edir."))
                        Button(tr("Test camera","Kameranı sına")) { guardApp.prepareCamera(test:true) }
                    }
                }
                if let note = guardApp.cameraNote { hint(note) }
                HStack {
                    Button(guardApp.owner == nil ? tr("Set up face profile","Üzümü tanıt") : tr("Re-enroll","Yenidən tanıt")) { guardApp.configureFace() }
                    Spacer()
                    if guardApp.owner != nil {
                        Button(tr("Delete profile","Profili sil"),role:.destructive) { guardApp.configureFace(remove:true) }
                    }
                }
            default:
                Text("Alabaş " + Release.current).font(.title2.bold())
                hint(tr("A playful overlay for short breaks. Use Control–Command–Q to lock your Mac.",
                        "Qısa fasilələr üçün əyləncəli örtük. Mac-i kilidləmək üçün Control–Command–Q bas."))
                setting(tr("Check GitHub daily","GitHub-ı gündəlik yoxla"),$guardApp.checkUpdates)
                hint(tr("When enabled, opening the menu checks GitHub Releases up to once a day. Installation is manual.",
                        "Aktivdirsə, menyunu açanda gündə bir dəfə GitHub Releases yoxlanır. Yeniləməni özün quraşdırırsan."))
                HStack {
                    Button(tr("Check for updates","Yeniləmələri yoxla")) { guardApp.checkRelease(manual:true) }
                        .disabled(guardApp.checking)
                    if guardApp.checking { ProgressView().controlSize(.small) }
                    Spacer()
                    updateLink
                }
                if let note = guardApp.updateNote { hint(note) }
                Link("GitHub ↗",destination:URL(string:"https://github.com/" + Release.repository)!)
            }
        }
    }

    @ViewBuilder private var updateLink: some View {
        if let version = guardApp.update {
            Link(tr("Update","Yenilə") + " " + version, destination:Release.page).foregroundStyle(mint)
        }
    }

    private func setting(_ title:String,_ value:Binding<Bool>) -> some View {
        HStack { Text(title); Spacer(); Toggle(title,isOn:value).labelsHidden() }
    }

    private func hint(_ text:String) -> some View {
        Text(text).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
    }

    private func primary(_ title:String, symbol:String = "pawprint.fill", action:@escaping () -> Void) -> some View {
        Button(action:action) {
            Label(title,systemImage:symbol).font(.system(size:15,weight:.semibold))
                .frame(maxWidth:.infinity,minHeight:42).foregroundStyle(ink)
                .background(mint,in:RoundedRectangle(cornerRadius:12))
        }.buttonStyle(.plain)
    }
}
