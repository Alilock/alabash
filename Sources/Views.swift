import SwiftUI

struct ShieldView: View {
    @ObservedObject var guardApp: GuardApp

    var body: some View {
        GuardScene(mode:guardApp.mode, greeting:guardApp.greeting.display(custom: guardApp.customGreeting), trigger:guardApp.trigger, message:guardApp.message,
                   authenticating:guardApp.authenticating, open:guardApp.authenticate)
    }
}

struct GuardScene: View {
    let mode: DogMode
    var greeting = Greeting.lunch.text
    var trigger: String?
    var message: String?
    var authenticating = false
    let open: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.06)
            if mode.gated { GateBackdrop(mode:mode) }
            DogStage(mode:mode)
                .padding(.top, mode.gated ? 48:0).padding(.bottom, mode.gated ? 157:10)
                .animation(.easeOut(duration:0.44), value:mode.gated)
                .allowsHitTesting(false)
            GateControls(mode:mode,greeting:greeting,trigger:trigger,message:message,authenticating:authenticating,open:open)
        }.preferredColorScheme(.dark)
    }
}

struct GateControls: View {
    let mode: DogMode
    var greeting = Greeting.lunch.text
    var trigger: String?
    var message: String?
    var authenticating = false
    let open: () -> Void

    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:9) {
                Image(systemName:"pawprint.fill").foregroundStyle(Color(nsColor: mode.color))
                Text(mode.gated ? "ALABAŞ" : mode.title).fontWeight(.bold)
                if mode.gated, let trigger { Text("·  " + trigger).foregroundStyle(.secondary) }
                if mode == .unclear { Text(tr("·  Look at the camera", "·  Kameraya bax")) }
            }
            .font(.system(size:13,design:.rounded))
            .padding(.horizontal,16).padding(.vertical,9).background(.black.opacity(0.77),in:Capsule())
            .padding(16)
            .frame(maxWidth:.infinity,alignment: mode.gated ? .center:.trailing)
            Spacer(minLength:0)
            if mode.gated {
                Text(mode == .alert ? greeting : Greeting.quiet.text)
                    .font(.system(size:30, weight:.bold,design:.rounded))
                    .lineLimit(1).minimumScaleFactor(0.55).shadow(color:.black,radius:5)
                Button(action:open) {
                    Label(authenticating ? tr("Authenticating…","Təsdiq gözlənilir…") : tr("Open screen","Ekranı aç"), systemImage:"touchid")
                        .font(.system(size:16,weight:.semibold)).frame(width:210,height:45)
                        .background(mint,in:Capsule()).foregroundStyle(ink).contentShape(Capsule())
                }
                .buttonStyle(.plain).keyboardShortcut(.defaultAction).disabled(authenticating).padding(.top,15)
                Text(message ?? tr("You can also press Return to open.", "Açmaq üçün Return düyməsini də basa bilərsən."))
                    .font(.system(size:13)).foregroundStyle(.white.opacity(0.8))
                    .padding(.top,10).padding(.bottom,25)
            }
        }.foregroundStyle(.white).padding(.horizontal,12)
    }
}

struct ScenePreview: View {
    @ObservedObject var guardApp: GuardApp
    @State var mode: DogMode
    let close: () -> Void

    var body: some View {
        VStack(spacing:0) {
            ZStack {
                LinearGradient(colors:[Color(red:0.10,green:0.19,blue:0.27),
                                       Color(red:0.34,green:0.55,blue:0.62)],
                               startPoint:.topLeading,endPoint:.bottomTrailing)
                GuardScene(mode:mode, greeting:guardApp.greeting.display(custom: guardApp.customGreeting),
                           trigger:mode == .alert ? tr("Click","Klik"):nil, open:close)
            }
            HStack {
                Button { guardApp.playBark(preview:true) } label: {
                    Label(tr("Test bark","Səsi sına"), systemImage: "speaker.wave.2")
                }
                Picker(tr("Scene","Səhnə"),selection:$mode) {
                ForEach(DogMode.allCases,id:\.self) { Text($0.title).tag($0) }
                }.pickerStyle(.segmented).labelsHidden()
            }.padding(15).background(ink)
        }.preferredColorScheme(.dark)
    }
}
