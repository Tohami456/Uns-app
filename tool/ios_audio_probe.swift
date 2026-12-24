// تجربة ضابطة للفحص: هل يشغّل المحاكي نفسه ملفًا صوتيًا بلا التطبيق ولا حزمه؟
import AVFoundation

setvbuf(stdout, nil, _IONBF, 0)
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let item = AVPlayerItem(url: url)
let player = AVPlayer(playerItem: item)
player.play()
let end = Date().addingTimeInterval(20)
while item.status == .unknown && Date() < end {
  RunLoop.main.run(until: Date().addingTimeInterval(0.2))
}
RunLoop.main.run(until: Date().addingTimeInterval(1))
let name = [0: "unknown (never ready)", 1: "ready", 2: "failed"][item.status.rawValue] ?? "?"
print(
  "simulator audio without the app: \(name), position \(player.currentTime().seconds), error \(String(describing: item.error))"
)
