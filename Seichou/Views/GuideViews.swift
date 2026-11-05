import SwiftUI

// MARK: - サイズの目安（無料）

enum SizeAdvice {
    static let clothingSizes = [50, 60, 70, 80, 90, 95, 100, 110, 120, 130, 140, 150, 160]

    /// 各サイズの身長範囲（となりのサイズとの中間で区切る）
    static func range(_ i: Int) -> (lo: Double, hi: Double) {
        let s = Double(clothingSizes[i])
        let lo = i == 0 ? s - 5 : (Double(clothingSizes[i - 1]) + s) / 2
        let hi = i == clothingSizes.count - 1 ? s + 5 : (s + Double(clothingSizes[i + 1])) / 2
        return (lo, hi)
    }

    struct Clothing { let size: Int; let lo: Double; let hi: Double; let next: Int?; let nearNext: Bool }

    static func clothing(height h: Double) -> Clothing {
        var idx = clothingSizes.count - 1
        for i in clothingSizes.indices where h < range(i).hi { idx = i; break }
        let r = range(idx)
        let next = idx + 1 < clothingSizes.count ? clothingSizes[idx + 1] : nil
        return Clothing(size: clothingSizes[idx], lo: r.lo, hi: r.hi, next: next, nearNext: next != nil && r.hi - h <= 3)
    }

    /// 足の長さ＋0.5〜1.0cm（捨て寸）を0.5cm単位に
    static func shoe(foot f: Double) -> (now: Double, next: Double) {
        let now = (ceil((f + 0.5) * 2) / 2)
        return (now, now + 0.5)
    }
}

struct SizeGuideCard: View {
    let child: Child
    var onInput: () -> Void
    @State private var guide = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("お店で選ぶサイズの目安", systemImage: "bag.fill").font(.headline).foregroundStyle(Theme.accent)
                Spacer()
                Button { guide = true } label: { Label("測り方", systemImage: "questionmark.circle") }.font(.subheadline)
            }
            if let (h, _) = child.latest(\.height) {
                let c = SizeAdvice.clothing(height: h)
                row(icon: "tshirt.fill", color: Theme.color(2), title: "服", value: "\(c.size)",
                    detail: "身長 \(Fmt.n(h))cm → \(Fmt.n(c.lo))〜\(Fmt.n(c.hi))cmくらいの子向け",
                    badge: c.nearNext ? "もうすぐ次のサイズ（\(c.next!)）" : nil)
            } else {
                missing("身長を入れると服のサイズの目安が出ます")
            }
            if let (f, _) = child.latest(\.foot) {
                let s = SizeAdvice.shoe(foot: f)
                row(icon: "shoeprints.fill", color: Theme.color(3), title: "靴", value: "\(Fmt.n(s.now))cm",
                    detail: "足の長さ \(Fmt.n(f))cm＋つま先のゆとり0.5〜1cm。次は\(Fmt.n(s.next))cm", badge: nil)
            } else {
                missing("足の長さを入れると靴のサイズの目安が出ます")
            }
            if child.latest(\.height) == nil || child.latest(\.foot) == nil {
                Button(action: onInput) { Label("身長・足を入力する", systemImage: "plus.circle.fill").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)
            }
            Text("あくまで目安です。ブランドや服の形でサイズ感は変わるので、迷ったら試着や大きめを選んでください。")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Theme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .sheet(isPresented: $guide) { NavigationStack { MeasureGuideView().toolbar { Button("閉じる") { guide = false } } } }
    }

    func row(icon: String, color: Color, title: String, value: String, detail: String, badge: String?) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon).font(.title2).foregroundStyle(.white)
                .frame(width: 44, height: 44).background(color.gradient, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(title).font(.subheadline.bold()).foregroundStyle(.secondary)
                    Text(value).font(.title.bold()).monospacedDigit()
                    if let badge { Text(badge).font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Theme.warm.opacity(0.2), in: Capsule()).foregroundStyle(Theme.warm) }
                }
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
    func missing(_ t: String) -> some View {
        Label(t, systemImage: "info.circle").font(.subheadline).foregroundStyle(.secondary)
    }
}

// MARK: - 測り方ガイド（無料）

struct MeasureGuideView: View {
    var body: some View {
        List {
            Section {
                Text("家にあるメジャーで、だいたいの数字が測れれば大丈夫です。服や靴を買う前に、月に1回くらい測るのがおすすめです。")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            item(title: "身長", art: AnyView(HeightArt()), steps: [
                "靴下をぬいで、かべにかかと・おしり・背中をつけて立つ",
                "あごを軽く引いて、まっすぐ前を見る",
                "頭のてっぺんに本や定規を水平にあて、かべに印をつける",
                "床から印までをメジャーで測る（寝ている赤ちゃんは寝かせたまま頭〜かかと）",
            ])
            item(title: "足の長さ", art: AnyView(FootArt()), steps: [
                "紙を床に置き、かかとをかべにつけて立つ（体重をかける）",
                "いちばん長い指の先に印をつける",
                "かべ（かかと）から印までを測る。左右で長い方を使う",
                "靴はこの長さ＋0.5〜1cmが目安です",
            ])
            item(title: "股下", art: AnyView(InseamArt()), steps: [
                "足を軽く開いてまっすぐ立つ",
                "股のつけ根から床までを、足の内側にそって測る",
                "ズボンの丈選びの目安になります",
            ])
            item(title: "体重", art: AnyView(WeightArt()), steps: [
                "大人が子どもを抱っこして測り、大人だけの体重を引く",
                "朝ごはんの前など、同じタイミングで測るとくらべやすい",
            ])
        }
        .navigationTitle("測り方ガイド")
        .navigationBarTitleDisplayMode(.inline)
    }

    func item(title: String, art: AnyView, steps: [String]) -> some View {
        Section(title) {
            HStack { Spacer(); art.frame(height: 120); Spacer() }.padding(.vertical, 6)
            ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)").font(.caption.bold()).foregroundStyle(.white)
                        .frame(width: 22, height: 22).background(Theme.accent, in: Circle())
                    Text(s).font(.subheadline)
                }
            }
        }
    }
}

private struct HeightArt: View {
    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            Rectangle().fill(Color.gray.opacity(0.25)).frame(width: 10)
            ZStack(alignment: .top) {
                Image(systemName: "figure.stand").resizable().scaledToFit().frame(height: 100).foregroundStyle(Theme.color(0))
                Rectangle().fill(Theme.warm).frame(width: 60, height: 4).offset(x: -10, y: -6)
            }.frame(height: 110, alignment: .bottom)
            VStack { Image(systemName: "arrowtriangle.up.fill"); Rectangle().frame(width: 2); Image(systemName: "arrowtriangle.down.fill") }
                .font(.caption2).foregroundStyle(Theme.accent).frame(height: 110).padding(.leading, 6)
        }.overlay(alignment: .bottom) { Rectangle().fill(Color.gray.opacity(0.4)).frame(height: 3) }
    }
}

private struct FootArt: View {
    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(Color.gray.opacity(0.25)).frame(width: 10)
            ZStack {
                Capsule().fill(Theme.color(3).opacity(0.85)).frame(width: 140, height: 52)
                HStack(spacing: 3) { ForEach(0..<5) { i in Circle().fill(Theme.color(3)).frame(width: CGFloat(14 - i * 2)) } }
                    .rotationEffect(.degrees(90)).offset(x: 78)
            }
            Rectangle().fill(Theme.warm).frame(width: 3, height: 70).padding(.leading, 8)
        }
        .overlay(alignment: .bottom) {
            HStack(spacing: 2) { Image(systemName: "arrow.left"); Rectangle().frame(height: 2); Image(systemName: "arrow.right") }
                .foregroundStyle(Theme.accent).padding(.horizontal, 10).offset(y: 22)
        }
    }
}

private struct InseamArt: View {
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Image(systemName: "figure.stand").resizable().scaledToFit().frame(height: 110).foregroundStyle(Theme.color(4))
            VStack(spacing: 0) { Image(systemName: "arrowtriangle.up.fill"); Rectangle().frame(width: 2); Image(systemName: "arrowtriangle.down.fill") }
                .font(.caption2).foregroundStyle(Theme.warm).frame(height: 55)
        }
    }
}

private struct WeightArt: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "figure.and.child.holdinghands").font(.system(size: 54)).foregroundStyle(Theme.color(1))
            Image(systemName: "minus").font(.title2)
            Image(systemName: "figure.stand").font(.system(size: 54)).foregroundStyle(Color.gray)
            Image(systemName: "equal").font(.title2)
            Image(systemName: "scalemass.fill").font(.system(size: 44)).foregroundStyle(Theme.accent)
        }
    }
}

// MARK: - はじめての案内

struct OnboardingView: View {
    var onDone: () -> Void
    @State private var page: Int
    init(startPage: Int = 0, onDone: @escaping () -> Void) { _page = State(initialValue: startPage); self.onDone = onDone }

    let steps: [(icon: String, color: Color, title: String, text: String)] = [
        ("person.crop.circle.badge.plus", Theme.color(0), "子どもを登録", "右上の＋から、名前（ニックネームでOK）を登録します。誕生日は入れなくても使えます。"),
        ("ruler.fill", Theme.color(3), "身長・足を測って入力", "メジャーで身長と足の長さを測って「記録する」から入力。測り方はアプリの中でいつでも見られます。"),
        ("bag.fill", Theme.color(2), "お店で選ぶサイズがわかる", "記録から、服と靴のサイズの目安を表示します。お店でこの画面を見ればOK。"),
    ]

    var body: some View {
        VStack {
            HStack { Spacer(); Button("スキップ") { onDone() }.padding() }
            TabView(selection: $page) {
                ForEach(steps.indices, id: \.self) { i in
                    VStack(spacing: 24) {
                        Spacer()
                        Image(systemName: steps[i].icon).font(.system(size: 72)).foregroundStyle(.white)
                            .frame(width: 150, height: 150).background(steps[i].color.gradient, in: Circle())
                        Text("ステップ \(i + 1)").font(.subheadline.bold()).foregroundStyle(Theme.accent)
                        Text(steps[i].title).font(.title.bold())
                        Text(steps[i].text).font(.body).multilineTextAlignment(.center).foregroundStyle(.secondary).padding(.horizontal, 32)
                        Spacer()
                    }.tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            Button {
                if page < steps.count - 1 { withAnimation { page += 1 } } else { onDone() }
            } label: {
                Text(page < steps.count - 1 ? "次へ" : "はじめる").bold().frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent).padding(.horizontal, 24).padding(.bottom, 24)
        }
    }
}
