import Cocoa
import SpriteKit

let GRAVITY: CGFloat = 9.8 * 4
let MAX_PULL: CGFloat = 160
let LAUNCH_MULT: CGFloat = 4

class GameScene: SKScene {
    let slingshotPos = CGPoint(x: 120, y: 70)
    var score = 0
    var scoreLabel: SKLabelNode?
    var isDragging = false
    var pullPos = CGPoint.zero
    var trajectory: SKShapeNode?
    var band1: SKShapeNode?
    var band2: SKShapeNode?
    var aim: SKShapeNode?
    var targets: [SKNode] = []
    var ammo = 5
    var ammoLabel: SKLabelNode?
    var gameEnded = false
    var gameCallback: ((String) -> Void)?
    var winLayer: SKNode?

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        scaleMode = .resizeFill
        physicsWorld.gravity = CGVector(dx: 0, dy: -GRAVITY)
        physicsBody = SKPhysicsBody(edgeLoopFrom: CGRect(x: 0, y: -10, width: size.width, height: size.height + 20))
        physicsBody?.friction = 0.4
        physicsBody?.restitution = 0.3
        buildSlingshot()
        buildUI()
        buildTargets()
    }

    func scenePoint(_ event: NSEvent) -> CGPoint {
        let ml = NSEvent.mouseLocation
        let wf = (view?.window?.frame)!
        return CGPoint(x: ml.x - wf.minX, y: ml.y - wf.minY)
    }

    func buildSlingshot() {
        let dot = SKShapeNode(circleOfRadius: 4)
        dot.fillColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        dot.strokeColor = .clear
        dot.position = slingshotPos
        dot.zPosition = 10
        addChild(dot)

        for r: CGFloat in [24, 16, 8] {
            let ring = SKShapeNode(circleOfRadius: r)
            ring.position = slingshotPos
            ring.strokeColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.4 + (r / 40))
            ring.fillColor = .clear
            ring.lineWidth = 1.5
            ring.zPosition = 9
            addChild(ring)
        }
    }

    func buildUI() {
        let bar = SKShapeNode(rect: CGRect(x: 0, y: size.height - 40, width: size.width, height: 40))
        bar.fillColor = NSColor.black.withAlphaComponent(0.5)
        bar.strokeColor = .clear
        bar.zPosition = 100
        addChild(bar)

        scoreLabel = SKLabelNode(text: "Score: 0")
        scoreLabel?.position = CGPoint(x: 110, y: size.height - 26)
        scoreLabel?.fontName = "Menlo-Bold"
        scoreLabel?.fontSize = 16
        scoreLabel?.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        scoreLabel?.zPosition = 101
        addChild(scoreLabel!)

        ammoLabel = SKLabelNode(text: "\u{25CF} \u{25CF} \u{25CF} \u{25CF} \u{25CF}")
        ammoLabel?.position = CGPoint(x: size.width - 130, y: size.height - 26)
        ammoLabel?.fontName = "Menlo-Bold"
        ammoLabel?.fontSize = 14
        ammoLabel?.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        ammoLabel?.zPosition = 101
        addChild(ammoLabel!)

        let h = SKLabelNode(text: "[R] restart  [\u{2318}G] exit")
        h.position = CGPoint(x: size.width / 2, y: size.height - 26)
        h.fontName = "Menlo"
        h.fontSize = 11
        h.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.35)
        h.zPosition = 101
        addChild(h)
    }

    func buildTargets() {
        let colors: [NSColor] = [
            NSColor(red: 1, green: 0.2, blue: 0.2, alpha: 1),
            NSColor(red: 1, green: 0.6, blue: 0, alpha: 1),
            NSColor(red: 0.2, green: 0.6, blue: 1, alpha: 1),
            NSColor(red: 1, green: 0.9, blue: 0, alpha: 1),
            NSColor(red: 0, green: 1, blue: 0.25, alpha: 1),
        ]
        let patterns = [
            [(0,0,28,28)],  // single
            [(0,0,28,28),(0,30,28,28)],  // stack of 2
            [(0,0,28,28),(0,30,28,28),(0,60,28,28)],  // stack of 3
            [(0,0,28,28),(0,30,28,28),(-20,60,28,28),(20,60,28,28)],  // pyramid
            [(-20,0,24,24),(20,0,24,24),(0,28,24,24)],  // triangle
            [(0,0,28,28),(-30,0,24,24),(30,0,24,24),(0,30,24,24)],  // cross
        ]
        let spacing: CGFloat = 90
        let startX: CGFloat = size.width * 0.4
        let groundY: CGFloat = 30
        var col = 0

        for _ in 0..<4 {
            let pat = patterns.randomElement()!
            let baseX = startX + CGFloat(col) * spacing + CGFloat.random(in: -15...15)
            let baseY = groundY
            let c = colors.randomElement()!
            for (rx, ry, w, h) in pat {
                let rect = CGRect(x: -w/2, y: -h/2, width: w, height: h)
                let box = SKShapeNode(rect: rect, cornerRadius: 2)
                box.position = CGPoint(x: baseX + CGFloat(rx), y: baseY + CGFloat(ry))
                box.fillColor = c.withAlphaComponent(0.55)
                box.strokeColor = c
                box.lineWidth = 1.2
                box.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: w-2, height: h-2))
                box.physicsBody?.restitution = 0.2
                box.physicsBody?.friction = 0.7
                box.physicsBody?.mass = 0.6
                box.physicsBody?.linearDamping = 0.1
                addChild(box)
                targets.append(box)
            }
            col += 1
        }
    }

    func handleMouseDown(_ event: NSEvent) {
        let pos = scenePoint(event)
        guard distance(pos, slingshotPos) < 60, ammo > 0, !gameEnded else { return }
        isDragging = true
        pullPos = pos

        aim = SKShapeNode(circleOfRadius: 10)
        aim!.fillColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.4)
        aim!.strokeColor = .clear
        aim!.zPosition = 50
        addChild(aim!)

        trajectory = SKShapeNode()
        trajectory!.strokeColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.25)
        trajectory!.lineWidth = 1
        trajectory!.zPosition = 5
        addChild(trajectory!)

        band1 = SKShapeNode()
        band1!.strokeColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.35)
        band1!.lineWidth = 2.5
        band1!.zPosition = 11
        addChild(band1!)

        band2 = SKShapeNode()
        band2!.strokeColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.35)
        band2!.lineWidth = 2.5
        band2!.zPosition = 11
        addChild(band2!)
    }

    func handleMouseDrag(_ event: NSEvent) {
        guard isDragging else { return }
        pullPos = scenePoint(event)

        let dx = slingshotPos.x - pullPos.x
        let dy = slingshotPos.y - pullPos.y
        let dist = min(sqrt(dx*dx + dy*dy), MAX_PULL)
        if dist < 1 { return }
        let nx = dx / sqrt(dx*dx + dy*dy)
        let ny = dy / sqrt(dx*dx + dy*dy)

        aim?.position = CGPoint(x: slingshotPos.x - nx * dist, y: slingshotPos.y - ny * dist)

        let b1 = CGMutablePath()
        b1.move(to: CGPoint(x: slingshotPos.x - 8, y: slingshotPos.y - 4))
        b1.addLine(to: CGPoint(x: slingshotPos.x - nx * dist, y: slingshotPos.y - ny * dist))
        band1?.path = b1

        let b2 = CGMutablePath()
        b2.move(to: CGPoint(x: slingshotPos.x + 8, y: slingshotPos.y - 4))
        b2.addLine(to: CGPoint(x: slingshotPos.x - nx * dist, y: slingshotPos.y - ny * dist))
        band2?.path = b2

        let lx = nx * dist * LAUNCH_MULT
        let ly = ny * dist * LAUNCH_MULT
        let tp = CGMutablePath()
        var px = slingshotPos.x
        var py = slingshotPos.y
        var vx = lx
        var vy = ly
        tp.move(to: CGPoint(x: px, y: py))
        for _ in 0..<35 {
            vy -= GRAVITY * 0.028
            vx *= 0.97
            px += vx * 0.028
            py += vy * 0.028
            if py < 5 { break }
            tp.addLine(to: CGPoint(x: px, y: py))
        }
        trajectory?.path = tp
    }

    func handleMouseUp(_ event: NSEvent) {
        guard isDragging else { return }
        isDragging = false

        aim?.removeFromParent(); aim = nil
        trajectory?.removeFromParent(); trajectory = nil
        band1?.removeFromParent(); band1 = nil
        band2?.removeFromParent(); band2 = nil

        let pos = scenePoint(event)
        let dx = slingshotPos.x - pos.x
        let dy = slingshotPos.y - pos.y
        let dist = min(sqrt(dx*dx + dy*dy), MAX_PULL)
        guard dist > 15 else { return }
        let nx = dx / max(sqrt(dx*dx + dy*dy), 1)
        let ny = dy / max(sqrt(dx*dx + dy*dy), 1)

        let ball = SKShapeNode(circleOfRadius: 9)
        ball.fillColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        ball.strokeColor = NSColor(red: 0.3, green: 1, blue: 0.5, alpha: 0.4)
        ball.lineWidth = 1
        ball.glowWidth = 4
        ball.position = slingshotPos
        ball.zPosition = 20
        ball.physicsBody = SKPhysicsBody(circleOfRadius: 9)
        ball.physicsBody?.restitution = 0.4
        ball.physicsBody?.friction = 0.3
        ball.physicsBody?.mass = 0.5
        ball.physicsBody?.linearDamping = 0.05
        addChild(ball)
        ball.physicsBody?.applyImpulse(CGVector(dx: nx * dist * LAUNCH_MULT,
                                                dy: ny * dist * LAUNCH_MULT))

        ammo -= 1
        updateAmmo()

        run(SKAction.sequence([
            .wait(forDuration: 6),
            .run { ball.removeFromParent() }
        ]))
    }

    func updateAmmo() {
        let filled = String(repeating: "\u{25CF} ", count: ammo)
        let empty = String(repeating: "\u{25CB} ", count: 5 - ammo)
        ammoLabel?.text = filled + empty
    }

    func spawnExplosion(at pos: CGPoint) {
        for _ in 0..<12 {
            let p = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...4))
            p.fillColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.7)
            p.strokeColor = .clear
            p.position = pos
            p.zPosition = 30
            p.physicsBody = SKPhysicsBody(circleOfRadius: p.frame.width / 2)
            p.physicsBody?.mass = 0.05
            p.physicsBody?.restitution = 0.6
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let speed = CGFloat.random(in: 80...200)
            p.physicsBody?.applyImpulse(CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed))
            addChild(p)
            run(.sequence([.wait(forDuration: 1.5), .run { p.removeFromParent() }]))
        }
    }

    func scorePopup(_ txt: String, at pos: CGPoint) {
        let l = SKLabelNode(text: txt)
        l.fontName = "Menlo-Bold"
        l.fontSize = 20
        l.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        l.position = pos
        l.zPosition = 50
        addChild(l)
        run(.sequence([
            .group([.moveBy(x: 0, y: 40, duration: 0.6), .fadeOut(withDuration: 0.6)]),
            .run { l.removeFromParent() }
        ]))
    }

    override func update(_ current: TimeInterval) {
        var hit: [SKNode] = []
        for t in targets {
            guard let b = t.physicsBody else { continue }
            let s = sqrt(b.velocity.dx * b.velocity.dx + b.velocity.dy * b.velocity.dy)
            if s > 120 || t.position.x < -80 || t.position.y < -80 ||
               t.position.x > size.width + 80 || t.position.y > size.height + 80 {
                hit.append(t)
                spawnExplosion(at: t.position)
                scorePopup("+10", at: t.position)
            }
        }
        for t in hit {
            t.removeFromParent()
            targets.removeAll { $0 == t }
            score += 10
            scoreLabel?.text = "Score: \(score)"
        }
    }

    override func didSimulatePhysics() {
        guard !gameEnded else { return }
        if ammo == 0 {
            let moving = targets.filter {
                guard let b = $0.physicsBody else { return false }
                return sqrt(b.velocity.dx * b.velocity.dx + b.velocity.dy * b.velocity.dy) > 30
            }
            if moving.isEmpty {
                gameEnded = true
                let remaining = targets.filter { $0.parent != nil }
                gameCallback?(remaining.isEmpty ? "win" : "lose")
            }
        }
    }

    override func mouseDown(with event: NSEvent) { handleMouseDown(event) }
    override func mouseDragged(with event: NSEvent) { handleMouseDrag(event) }
    override func mouseUp(with event: NSEvent) { handleMouseUp(event) }
}

class ClockWindow: NSWindow {
    var dragStart: NSPoint?
    var windowStart: NSPoint?
    var hidden = false
    var velX: CGFloat = 0
    var velY: CGFloat = 0
    var physicsTimer: Timer?
    var dragging = false
    var lastDrag: NSPoint?
    var lastDragTime: Date?
    var gameMode = false

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    override func rightMouseDown(with event: NSEvent) {
        guard !gameMode else { return }
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Game (\u{2318}G)", action: #selector(launchGame), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Hide (\u{2318}V)", action: #selector(toggleHide), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit (\u{2318}Q)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        menu.popUp(positioning: nil, at: event.locationInWindow, in: contentView)
    }

    @objc func toggleHide() {
        guard !gameMode else { return }
        hidden.toggle()
        alphaValue = hidden ? 0 : 1
    }

    @objc func launchGame() {
        guard !gameMode else { return }
        gameMode = true
        physicsTimer?.invalidate()
        physicsTimer = nil
        (NSApp.delegate as? AppDelegate)?.enterGameMode()
    }

    func exitGame() {
        gameMode = false
        (NSApp.delegate as? AppDelegate)?.exitGameMode()
    }

    override func mouseDown(with event: NSEvent) {
        if gameMode, let s = (NSApp.delegate as? AppDelegate)?.gameScene { s.mouseDown(with: event) }
        else { clockMouseDown(event) }
    }
    override func mouseDragged(with event: NSEvent) {
        if gameMode, let s = (NSApp.delegate as? AppDelegate)?.gameScene { s.mouseDragged(with: event) }
        else { clockMouseDrag(event) }
    }
    override func mouseUp(with event: NSEvent) {
        if gameMode, let s = (NSApp.delegate as? AppDelegate)?.gameScene { s.mouseUp(with: event) }
        else { clockMouseUp(event) }
    }

    func clockMouseDown(_ event: NSEvent) {
        dragging = true
        physicsTimer?.invalidate(); physicsTimer = nil
        velX = 0; velY = 0
        let sp = NSEvent.mouseLocation
        dragStart = sp; windowStart = frame.origin; lastDrag = sp; lastDragTime = Date()
    }

    func clockMouseDrag(_ event: NSEvent) {
        guard let start = dragStart, let wStart = windowStart else { return }
        let sp = NSEvent.mouseLocation
        setFrameOrigin(NSPoint(x: wStart.x + sp.x - start.x, y: wStart.y + sp.y - start.y))
        if let last = lastDrag, let lt = lastDragTime {
            let dt = max(event.timestamp - lt.timeIntervalSince1970, 0.001)
            velX = (sp.x - last.x) / CGFloat(dt * 60)
            velY = (sp.y - last.y) / CGFloat(dt * 60)
        }
        lastDrag = sp; lastDragTime = Date(timeIntervalSince1970: event.timestamp)
    }

    func clockMouseUp(_ event: NSEvent) {
        dragging = false
        UserDefaults.standard.set(frame.origin.x, forKey: "clockX")
        UserDefaults.standard.set(frame.origin.y, forKey: "clockY")
        dragStart = nil; windowStart = nil; lastDrag = nil; lastDragTime = nil
        startPhysics()
    }

    func startPhysics() {
        let sf = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let minX = sf.minX, maxX = sf.maxX - 160, minY = sf.minY, maxY = sf.maxY - 30
        physicsTimer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { [weak self] t in
            guard let self = self, !self.dragging else { return }
            self.velY += 0.6
            let spd = sqrt(self.velX * self.velX + self.velY * self.velY)
            if spd > 0 {
                if self.frame.origin.y > minY + 2 { self.velX *= 0.97; self.velY *= 0.97 }
                else { self.velX *= 0.85; self.velY *= 0.85 }
            }
            var nx = self.frame.origin.x + self.velX
            var ny = self.frame.origin.y - self.velY
            if nx < minX { nx = minX; self.velX = -self.velX * 0.55 }
            if nx > maxX { nx = maxX; self.velX = -self.velX * 0.55 }
            if ny < minY { ny = minY; self.velY = -self.velY * 0.55; self.velX *= 0.85 }
            if ny > maxY { ny = maxY; self.velY = -self.velY * 0.55 }
            if abs(self.velY) < 0.3 && abs(self.velX) < 0.3 && abs(ny - minY) < 1 {
                self.velX = 0; self.velY = 0; t.invalidate(); self.physicsTimer = nil
            }
            self.setFrameOrigin(NSPoint(x: nx, y: ny))
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: ClockWindow!
    var label: NSTextField!
    var skView: SKView?
    var gameScene: GameScene?
    var savedFrame: NSRect?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        let defaults = UserDefaults.standard
        let sx = defaults.double(forKey: "clockX"), sy = defaults.double(forKey: "clockY")
        let sf = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)

        window = ClockWindow(contentRect: NSRect(
            x: sx > 0 ? sx : sf.maxX - 170, y: sy > 0 ? sy : sf.maxY - 36,
            width: 160, height: 30
        ), styleMask: [.borderless], backing: .buffered, defer: false)
        window.backgroundColor = .clear; window.isOpaque = false; window.hasShadow = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        let para = NSMutableParagraphStyle()
        para.alignment = .center
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Menlo", size: 22) ?? NSFont.monospacedDigitSystemFont(ofSize: 22, weight: .bold),
            .foregroundColor: NSColor(red: 0, green: 1, blue: 0.25, alpha: 1),
            .paragraphStyle: para
        ]
        label = NSTextField(labelWithAttributedString: NSAttributedString(string: df.string(from: Date()), attributes: attrs))
        label.frame = NSRect(x: 0, y: 2, width: 160, height: 26)
        label.drawsBackground = false
        window.contentView = label
        window.makeKeyAndOrderFront(nil)

        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            self.label.attributedStringValue = NSAttributedString(string: df.string(from: Date()), attributes: attrs)
        }

        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            if self.window.gameMode {
                if event.keyCode == 5 && event.modifierFlags.contains(.command) { self.window.exitGame(); return nil }
                if event.keyCode == 15 { self.restartGame(); return nil }
                if event.keyCode == 12 && event.modifierFlags.contains(.command) { NSApp.terminate(nil); return nil }
                return nil
            } else {
                if event.keyCode == 9 && event.modifierFlags.contains(.command) { self.window.toggleHide(); return nil }
                if event.keyCode == 5 && event.modifierFlags.contains(.command) { self.window.launchGame(); return nil }
                if event.keyCode == 12 && event.modifierFlags.contains(.command) { NSApp.terminate(nil); return nil }
                return event
            }
        }
        window.startPhysics()
    }

    func enterGameMode() {
        savedFrame = window.frame
        let sf = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        skView = SKView(frame: NSRect(x: 0, y: 0, width: sf.width, height: sf.height))
        skView?.allowsTransparency = true; skView?.ignoresSiblingOrder = true

        gameScene = GameScene(size: CGSize(width: sf.width, height: sf.height))
        gameScene?.gameCallback = { [weak self] cmd in
            if cmd == "win" { self?.showResult("You Win!") }
            if cmd == "lose" { self?.showResult("Game Over") }
        }
        skView?.presentScene(gameScene)
        window.contentView = skView
        window.setFrame(sf, display: true)
        window.makeFirstResponder(skView)
    }

    func showResult(_ text: String) {
        guard let gs = gameScene, gs.winLayer == nil else { return }
        let layer = SKNode(); layer.zPosition = 200
        gs.winLayer = layer
        gs.addChild(layer)

        let bg = SKShapeNode(rect: CGRect(x: 0, y: 0, width: gs.size.width, height: gs.size.height))
        bg.fillColor = NSColor.black.withAlphaComponent(0.3); bg.strokeColor = .clear
        layer.addChild(bg)

        let l = SKLabelNode(text: text)
        l.fontName = "Menlo-Bold"; l.fontSize = 48
        l.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        l.position = CGPoint(x: gs.size.width / 2, y: gs.size.height / 2 + 20)
        layer.addChild(l)

        let h = SKLabelNode(text: "[R] restart  [\u{2318}G] exit")
        h.fontName = "Menlo"; h.fontSize = 18
        h.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.6)
        h.position = CGPoint(x: gs.size.width / 2, y: gs.size.height / 2 - 30)
        layer.addChild(h)
    }

    func restartGame() {
        guard let gs = gameScene else { return }
        gs.winLayer?.removeFromParent(); gs.winLayer = nil
        gs.removeAllChildren()
        gs.gameEnded = false; gs.score = 0; gs.ammo = 5; gs.targets = []
        gs.buildSlingshot(); gs.buildUI(); gs.buildTargets()
    }

    func exitGameMode() {
        skView?.presentScene(nil); skView?.removeFromSuperview()
        skView = nil; gameScene = nil
        window.contentView = label
        window.setFrame(savedFrame ?? NSRect(x: 100, y: 100, width: 160, height: 30), display: true)
    }
}

func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
    sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y))
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
