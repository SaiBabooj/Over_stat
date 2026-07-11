import Cocoa
import SpriteKit

let GRAVITY: CGFloat = 9.8 * 4
let MAX_PULL: CGFloat = 180
let LAUNCH_MULT: CGFloat = 4.5

// MARK: - Game Scene
class GameScene: SKScene {
    var slingshotPos: CGPoint = .zero
    var score = 0
    var scoreLabel: SKLabelNode?
    var isDragging = false
    var projectile: SKNode?
    var trajectoryLine: SKShapeNode?
    var pullDot: SKShapeNode?
    var targets: [SKNode] = []
    var ammoLabel: SKLabelNode?
    var ammo = 5
    var gameEnded = false
    var gameCallback: ((String) -> Void)?

    override func didMove(to view: SKView) {
        backgroundColor = NSColor.clear
        scaleMode = .resizeFill
        slingshotPos = CGPoint(x: 130, y: 80)
        physicsWorld.gravity = CGVector(dx: 0, dy: -GRAVITY)
        setupBoundaries()
        setupSlingshot()
        setupUI()
        spawnTargets()
    }

    func setupBoundaries() {
        let wallBody = SKPhysicsBody(edgeLoopFrom: CGRect(x: 0, y: -20, width: size.width, height: size.height + 40))
        wallBody.friction = 0.4
        wallBody.restitution = 0.35
        let wallNode = SKNode()
        wallNode.physicsBody = wallBody
        addChild(wallNode)
    }

    func setupSlingshot() {
        for i in 0..<3 {
            let ring = SKShapeNode(circleOfRadius: 28 - CGFloat(i * 7))
            ring.position = slingshotPos
            ring.strokeColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1 - CGFloat(i) * 0.25)
            ring.fillColor = .clear
            ring.lineWidth = 1.5
            ring.glowWidth = 2
            addChild(ring)
        }
    }

    func setupUI() {
        let header = SKShapeNode(rect: CGRect(x: 0, y: size.height - 50, width: size.width, height: 50))
        header.fillColor = NSColor.black.withAlphaComponent(0.5)
        header.strokeColor = .clear
        addChild(header)

        scoreLabel = SKLabelNode(text: "Score: 0")
        scoreLabel?.position = CGPoint(x: 120, y: size.height - 32)
        scoreLabel?.fontName = "Menlo-Bold"
        scoreLabel?.fontSize = 18
        scoreLabel?.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        addChild(scoreLabel!)

        ammoLabel = SKLabelNode(text: "Balls: \(ammo)")
        ammoLabel?.position = CGPoint(x: size.width - 120, y: size.height - 32)
        ammoLabel?.fontName = "Menlo-Bold"
        ammoLabel?.fontSize = 18
        ammoLabel?.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        addChild(ammoLabel!)

        let hint = SKLabelNode(text: "[⌘G] exit  •  [R] restart")
        hint.position = CGPoint(x: size.width / 2, y: size.height - 32)
        hint.fontName = "Menlo"
        hint.fontSize = 11
        hint.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.4)
        addChild(hint)
    }

    func spawnTargets() {
        targets.forEach { $0.removeFromParent() }
        targets = []
        let count = Int.random(in: 5...9)

        let colors: [NSColor] = [
            NSColor(red: 1, green: 0.2, blue: 0.2, alpha: 1),
            NSColor(red: 1, green: 0.6, blue: 0, alpha: 1),
            NSColor(red: 0.2, green: 0.6, blue: 1, alpha: 1),
            NSColor(red: 1, green: 0.9, blue: 0, alpha: 1),
            NSColor(red: 0.8, green: 0.2, blue: 1, alpha: 1),
        ]

        for i in 0..<count {
            let x = CGFloat.random(in: size.width * 0.3...size.width * 0.85)
            let y = CGFloat.random(in: 60...size.height * 0.6)
            let w = CGFloat.random(in: 18...35)
            let h = CGFloat.random(in: 18...35)
            let color = colors[i % colors.count]

            let rect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
            let box = SKShapeNode(rect: rect, cornerRadius: 3)
            box.position = CGPoint(x: x, y: y)
            box.fillColor = color.withAlphaComponent(0.6)
            box.strokeColor = color
            box.lineWidth = 1.5
            box.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: w, height: h))
            box.physicsBody?.restitution = 0.25
            box.physicsBody?.friction = 0.6
            box.physicsBody?.mass = 0.5 + CGFloat.random(in: 0...1)
            addChild(box)
            targets.append(box)
        }
    }

    override func mouseDown(with event: NSEvent) {
        let pos = event.location(in: self)
        if distance(pos, slingshotPos) < 80 && ammo > 0 {
            isDragging = true
            pullDot = SKShapeNode(circleOfRadius: 8)
            pullDot?.fillColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
            pullDot?.strokeColor = .clear
            addChild(pullDot!)

            trajectoryLine = SKShapeNode()
            trajectoryLine?.strokeColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.35)
            trajectoryLine?.lineWidth = 1.5
            addChild(trajectoryLine!)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard isDragging else { return }
        let pos = event.location(in: self)
        let dx = slingshotPos.x - pos.x
        let dy = slingshotPos.y - pos.y
        let dist = min(sqrt(dx * dx + dy * dy), MAX_PULL)

        let nx = dx / max(sqrt(dx * dx + dy * dy), 1)
        let ny = dy / max(sqrt(dx * dx + dy * dy), 1)

        pullDot?.position = CGPoint(x: slingshotPos.x - nx * dist, y: slingshotPos.y - ny * dist)

        let launchX = nx * dist * LAUNCH_MULT
        let launchY = ny * dist * LAUNCH_MULT

        let path = CGMutablePath()
        var px = slingshotPos.x
        var py = slingshotPos.y
        var vx = launchX
        var vy = launchY
        path.move(to: CGPoint(x: px, y: py))
        for _ in 0..<40 {
            vy -= GRAVITY * 0.025
            vx *= 0.98
            px += vx * 0.025
            py += vy * 0.025
            if py < 0 { break }
            path.addLine(to: CGPoint(x: px, y: py))
        }
        trajectoryLine?.path = path
    }

    override func mouseUp(with event: NSEvent) {
        guard isDragging else { return }
        isDragging = false
        pullDot?.removeFromParent()
        pullDot = nil
        trajectoryLine?.removeFromParent()
        trajectoryLine = nil

        let pos = event.location(in: self)
        let dx = slingshotPos.x - pos.x
        let dy = slingshotPos.y - pos.y
        let dist = min(sqrt(dx * dx + dy * dy), MAX_PULL)
        let nx = dx / max(sqrt(dx * dx + dy * dy), 1)
        let ny = dy / max(sqrt(dx * dx + dy * dy), 1)

        if dist < 15 { return }

        let ball = SKShapeNode(circleOfRadius: 10)
        ball.fillColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        ball.strokeColor = NSColor(red: 0.3, green: 1, blue: 0.5, alpha: 0.5)
        ball.lineWidth = 1
        ball.glowWidth = 3
        ball.position = slingshotPos
        ball.physicsBody = SKPhysicsBody(circleOfRadius: 10)
        ball.physicsBody?.restitution = 0.45
        ball.physicsBody?.friction = 0.3
        ball.physicsBody?.mass = 0.4
        ball.physicsBody?.linearDamping = 0.1
        addChild(ball)

        ball.physicsBody?.applyImpulse(CGVector(dx: nx * dist * LAUNCH_MULT,
                                                dy: ny * dist * LAUNCH_MULT))
        projectile = ball

        ammo -= 1
        ammoLabel?.text = "Balls: \(ammo)"

        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
            ball.removeFromParent()
        }
    }

    override func update(_ current: TimeInterval) {
        var destroyed: [SKNode] = []
        for t in targets {
            guard let body = t.physicsBody else { continue }
            let speed = sqrt(body.velocity.dx * body.velocity.dx + body.velocity.dy * body.velocity.dy)
            if speed > 150 || t.position.x < -60 || t.position.y < -60 ||
               t.position.x > size.width + 60 || t.position.y > size.height + 60 {
                destroyed.append(t)
            }
        }
        for t in destroyed {
            t.removeFromParent()
            targets.removeAll { $0 == t }
            score += 10
            scoreLabel?.text = "Score: \(score)"
        }
    }

    override func didSimulatePhysics() {
        guard !gameEnded else { return }
        if ammo <= 0 && targets.allSatisfy({
            guard let b = $0.physicsBody else { return true }
            return sqrt(b.velocity.dx * b.velocity.dx + b.velocity.dy * b.velocity.dy) < 20
        }) {
            gameEnded = true
            let remaining = targets.filter { $0.parent != nil }
            if remaining.isEmpty {
                gameCallback?("win")
            } else {
                gameCallback?("lose")
            }
        }
    }
}

// MARK: - Clock Window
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
        menu.addItem(NSMenuItem(title: "Game (⌘G)", action: #selector(launchGame), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Hide (⌘V)", action: #selector(toggleHide), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit (⌘Q)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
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

        if let app = NSApp.delegate as? AppDelegate {
            app.enterGameMode()
        }
    }

    func exitGame() {
        gameMode = false
        if let app = NSApp.delegate as? AppDelegate {
            app.exitGameMode()
        }
    }

    override func mouseDown(with event: NSEvent) { handleMouseDown(event) }
    override func mouseDragged(with event: NSEvent) { handleMouseDrag(event) }
    override func mouseUp(with event: NSEvent) { handleMouseUp(event) }

    func handleMouseDown(_ event: NSEvent) {
        guard !gameMode else { return }
        dragging = true
        physicsTimer?.invalidate()
        physicsTimer = nil
        velX = 0; velY = 0
        let sp = NSEvent.mouseLocation
        dragStart = sp
        windowStart = frame.origin
        lastDrag = sp
        lastDragTime = Date()
    }

    func handleMouseDrag(_ event: NSEvent) {
        guard !gameMode, let start = dragStart, let wStart = windowStart else { return }
        let sp = NSEvent.mouseLocation
        setFrameOrigin(NSPoint(x: wStart.x + sp.x - start.x, y: wStart.y + sp.y - start.y))
        if let last = lastDrag, let lastTime = lastDragTime {
            let dt = max(event.timestamp - lastTime.timeIntervalSince1970, 0.001)
            velX = (sp.x - last.x) / CGFloat(dt * 60)
            velY = (sp.y - last.y) / CGFloat(dt * 60)
        }
        lastDrag = sp
        lastDragTime = Date(timeIntervalSince1970: event.timestamp)
    }

    func handleMouseUp(_ event: NSEvent) {
        guard !gameMode else { return }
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
            let gravity: CGFloat = 0.6, bounce: CGFloat = 0.55, airDrag: CGFloat = 0.97
            let groundFriction: CGFloat = 0.85, minVel: CGFloat = 0.3

            self.velY += gravity
            let speed = sqrt(self.velX * self.velX + self.velY * self.velY)
            if speed > 0 {
                if self.frame.origin.y > minY + 2 {
                    self.velX *= airDrag; self.velY *= airDrag
                } else {
                    self.velX *= groundFriction; self.velY *= groundFriction
                }
            }

            var nx = self.frame.origin.x + self.velX
            var ny = self.frame.origin.y - self.velY
            if nx < minX { nx = minX; self.velX = -self.velX * bounce }
            if nx > maxX { nx = maxX; self.velX = -self.velX * bounce }
            if ny < minY { ny = minY; self.velY = -self.velY * bounce; self.velX *= groundFriction }
            if ny > maxY { ny = maxY; self.velY = -self.velY * bounce }

            if abs(self.velY) < minVel && abs(self.velX) < minVel && abs(ny - minY) < 1 {
                self.velX = 0; self.velY = 0
                t.invalidate(); self.physicsTimer = nil
            }
            self.setFrameOrigin(NSPoint(x: nx, y: ny))
        }
    }
}

// MARK: - App Delegate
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
        let sx = defaults.double(forKey: "clockX")
        let sy = defaults.double(forKey: "clockY")
        let sf = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)

        window = ClockWindow(contentRect: NSRect(
            x: sx > 0 ? sx : sf.maxX - 170,
            y: sy > 0 ? sy : sf.maxY - 36,
            width: 160, height: 30
        ), styleMask: [.borderless], backing: .buffered, defer: false)
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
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
                if event.keyCode == 5 && event.modifierFlags.contains(.command) {
                    self.window.exitGame()
                    return nil
                }
                if event.keyCode == 15 {
                    self.restartGame()
                    return nil
                }
                if event.keyCode == 12 && event.modifierFlags.contains(.command) {
                    NSApplication.shared.terminate(nil)
                    return nil
                }
                return nil
            } else {
                if event.keyCode == 9 && event.modifierFlags.contains(.command) {
                    self.window.toggleHide()
                    return nil
                }
                if event.keyCode == 5 && event.modifierFlags.contains(.command) {
                    self.window.launchGame()
                    return nil
                }
                if event.keyCode == 12 && event.modifierFlags.contains(.command) {
                    NSApplication.shared.terminate(nil)
                    return nil
                }
                return event
            }
        }

        window.startPhysics()
    }

    func enterGameMode() {
        savedFrame = window.frame
        let sf = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        skView = SKView(frame: NSRect(x: 0, y: 0, width: sf.width, height: sf.height))
        skView?.allowsTransparency = true
        skView?.ignoresSiblingOrder = true

        gameScene = GameScene(size: CGSize(width: sf.width, height: sf.height))
        gameScene?.gameCallback = { [weak self] cmd in
            if cmd == "win" { self?.showGameResult("You Win!") }
            if cmd == "lose" { self?.showGameResult("Game Over") }
        }

        skView?.presentScene(gameScene)

        window.contentView = skView
        window.setFrame(sf, display: true)
    }

    func showGameResult(_ text: String) {
        let label = SKLabelNode(text: text)
        label.fontName = "Menlo-Bold"
        label.fontSize = 48
        label.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 1)
        label.position = CGPoint(x: gameScene!.size.width / 2, y: gameScene!.size.height / 2 + 30)
        gameScene?.addChild(label)

        let hint = SKLabelNode(text: "[R] Restart  •  [⌘G] Exit")
        hint.fontName = "Menlo"
        hint.fontSize = 18
        hint.fontColor = NSColor(red: 0, green: 1, blue: 0.25, alpha: 0.6)
        hint.position = CGPoint(x: gameScene!.size.width / 2, y: gameScene!.size.height / 2 - 20)
        gameScene?.addChild(hint)
    }

    func restartGame() {
        guard gameScene != nil else { return }
        gameScene?.removeAllChildren()
        gameScene?.gameEnded = false
        gameScene?.score = 0
        gameScene?.ammo = 5
        gameScene?.targets = []
        gameScene?.setupSlingshot()
        gameScene?.setupUI()
        gameScene?.spawnTargets()
    }

    func exitGameMode() {
        skView?.presentScene(nil)
        skView?.removeFromSuperview()
        skView = nil
        gameScene = nil

        window.contentView = label
        let frame = savedFrame ?? NSRect(x: 100, y: 100, width: 160, height: 30)
        window.setFrame(frame, display: true)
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
