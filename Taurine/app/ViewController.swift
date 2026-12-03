//
//  ViewController.swift
//  Amfetamine
//
//  Created by 23 Aaron on 28/02/2021.
//

import UIKit
import MachO.dyld
import Darwin

private weak var activeTraceController: ViewController?

private func appendAmfetamineTrace(_ message: String) {
    let path = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Documents/amfetamine_trace.log")
    let line = "\(Date().timeIntervalSince1970) \(message)\n"
    guard let data = line.data(using: .utf8) else { return }
    if !FileManager.default.fileExists(atPath: path.deletingLastPathComponent().path) {
        try? FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
    }
    if !FileManager.default.fileExists(atPath: path.path) {
        FileManager.default.createFile(atPath: path.path, contents: nil)
    }
    guard let handle = try? FileHandle(forWritingTo: path) else { return }
    defer { try? handle.close() }
    do {
        try handle.seekToEnd()
        try handle.write(contentsOf: data)
    } catch {
        return
    }
}

@_cdecl("amfetamine_trace_callback")
func amfetamineTraceCallback(_ step: UnsafePointer<CChar>?) {
    guard let step = step else { return }
    let message = String(cString: step)
    appendAmfetamineTrace(message)
    activeTraceController?.displayTraceStep(message)
}

class ViewController: UIViewController, ElectraUI {
    
    var electra: Electra?
    
    fileprivate var scrollAnimationClosures: [() -> Void] = []
    private var popClosure: DispatchWorkItem?
    
    @IBOutlet weak var backgroundImage: UIImageView!
    @IBOutlet weak var backgroundOverlay: UIView!
    
    @IBOutlet weak var stackView: UIStackView!
    
    @IBOutlet weak var jailbreakButton: ProgressButton!
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var vibrancyView: UIVisualEffectView!
    @IBOutlet weak var updateOdysseyView: UIVisualEffectView!
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var switchesView: PanelStackView!
    
    @IBOutlet weak var themeCopyrightButton: UIButton!

    private let traceLabel = UILabel()
    private let stageLabel = UILabel()
    private let titleLabel = UILabel()
    private let deviceLabel = UILabel()
    private let settingsCard = UIView()
    private let tweaksControl = UISwitch()
    private let rootFSControl = UISwitch()
    private let backgroundGradientLayer = CAGradientLayer()
    private let buttonGradientLayer = CAGradientLayer()
    private let consoleCard = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let consoleTitle = UILabel()
    private let consoleDot = UIView()
    private let consoleTextView = UITextView()
    private var consoleLines: [String] = []
    private let logButton = UIButton(type: .system)
    private let settingsButton = UIButton(type: .system)
    private let celebrationEmitter = CAEmitterLayer()
    private let developerDiscordHandle = "@jopaoslapredick"

    @IBOutlet weak var enableTweaksSwitch: UISwitch!
    @IBOutlet weak var restoreRootfsSwitch: UISwitch!
    @IBOutlet weak var logSwitch: UISwitch!
    @IBOutlet weak var nonceSetter: TextButton!
    
    @IBOutlet weak var containerViewYConstraint: NSLayoutConstraint!
    
    private var themeImagePicker: ThemeImagePicker!
    private var activeColourDefault = ""
    private let colorPickerViewController = UIColorPickerViewController()
    
    private var currentView: (UIView & PanelView)?

    override func viewDidLoad() {
        super.viewDidLoad()
        activeTraceController = self
        trace_set_callback(amfetamineTraceCallback)
        UserDefaults.standard.register(defaults: ["amfetamine_show_console": true])
        view.backgroundColor = .clear
        for subview in view.subviews {
            subview.isHidden = true
        }
        configureOdysseyInterface()
        detectInterruptedJailbreak()
        if UserDefaults.standard.bool(forKey: "amfetamine_celebrate_pending") {
            UserDefaults.standard.set(false, forKey: "amfetamine_celebrate_pending")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                self.showCelebration()
            }
        }

        //This will reset user defaults, used it a lot for testing
        /*
        if let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
        }
        */
        
        currentView = switchesView
        nonceSetter.delegate = NonceManager.shared

        jailbreakButton?.setTitle("Jailbreak", for: .normal)
        
        if ExploitManager.shared.chosenExploit == .nullExploit {
            jailbreakButton?.isEnabled = false
            jailbreakButton?.setTitle("Unsupported", for: .normal)
        }
        
        if isJailbroken() {
            jailbreakButton?.isEnabled = false
            jailbreakButton?.setTitle("Jailbroken", for: .normal)
        }
        
        if getSafeEntitlements().count < 3 {
            self.showAlert("Sanity Check Failed",
                           "Your copy of Amfetamine has not been signed correctly. Please sign it properly to continue.",
                           sync: false)
            jailbreakButton.isEnabled = false
            jailbreakButton.setTitle("Sanity Check Failed", for: .normal)
        }
        
        let updateTapGestureRecogniser = UITapGestureRecognizer(target: self, action: #selector(shouldOpenUpdateLink))
        updateOdysseyView.addGestureRecognizer(updateTapGestureRecogniser)
        
        AppVersionManager.shared.doesApplicationRequireUpdate { result in
            switch result {
            case .failure(let error):
                print(error)
                return
            
            case .success(let updateRequired):
                if (updateRequired) {
                    DispatchQueue.main.async {
                        UIView.animate(withDuration: 0.5) {
                            self.updateOdysseyView.isHidden = false
                        }
                    }
                }
            }
        }
        
        self.themeImagePicker = ThemeImagePicker(presentationController: self, delegate: self)
        colorPickerViewController.delegate = self
        if UserDefaults.standard.string(forKey: "theme") == nil {
            UserDefaults.standard.set("reiCyber", forKey: "theme")
        }
        NotificationCenter.default.addObserver(self, selector: #selector(updateTheme), name: ThemesManager.themeChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.showColourPicker(_:)), name: ColourPickerCell.showColourPicker, object: nil)
        self.updateTheme()
    }
    
    @objc private func shouldOpenUpdateLink() {
        AppVersionManager.shared.launchBestUpdateApplication()
    }
    
    @objc func updateTheme() {
        let custom = UserDefaults.standard.string(forKey: "theme") == "custom"
        let customColour = UserDefaults.standard.string(forKey: "theme") == "customColourTheme"
        let theme = ThemesManager.shared.currentTheme
        
        let bgImage: UIImage?
        if custom {
            guard let customImage = ThemesManager.shared.customImage else {
                photoLibrary(nil)
                return
            }
            bgImage = customImage
        } else {
            bgImage = ThemesManager.shared.currentTheme.backgroundImage
        }
        
        if let bgImage = bgImage {
            if custom {
                backgroundImage.image = bgImage
            } else {
                let aspectHeight = self.view.bounds.height
                let aspectWidth = self.view.bounds.width
                    
                let maxDimension = max(aspectHeight, aspectWidth)
                let isiPad = UIDevice.current.userInterfaceIdiom == .pad
                
                backgroundImage.image = ImageProcess.sizeImage(image: bgImage,
                                                               aspectHeight: isiPad ? maxDimension : aspectHeight,
                                                               aspectWidth: isiPad ? maxDimension : aspectWidth,
                                                                center: ThemesManager.shared.currentTheme.backgroundCenter)
            }
        } else {
            backgroundImage.image = nil
        }
        
        if custom || customColour {
            vibrancyView.isHidden = !ThemesManager.shared.customThemeBlur
        } else {
            vibrancyView.isHidden = !theme.enableBlur
        }
        
        backgroundOverlay.backgroundColor = theme.backgroundOverlay ?? UIColor.clear
        themeCopyrightButton.isHidden = theme.copyrightString.isEmpty
        
    }
    
    func updateButton(_ title: String) {
        DispatchQueue.main.async {
            self.jailbreakButton.setTitle(title, for: .normal)
        }
    }

    private func configureOdysseyInterface() {
        [backgroundImage, backgroundOverlay, stackView, containerView, vibrancyView,
         updateOdysseyView, scrollView, switchesView, themeCopyrightButton].forEach {
            $0?.isHidden = true
        }
        view.backgroundColor = .black
        backgroundGradientLayer.removeFromSuperlayer()
        backgroundGradientLayer.colors = [UIColor.black.cgColor]
        backgroundGradientLayer.removeAllAnimations()
        view.layer.insertSublayer(backgroundGradientLayer, at: 0)

        titleLabel.text = "Amfetamine"
        titleLabel.textColor = .white
        titleLabel.font = UIFont.systemFont(ofSize: 36, weight: .heavy)
        titleLabel.layer.shadowOpacity = 0
        titleLabel.textAlignment = .center

        settingsButton.setTitle("Settings", for: .normal)
        settingsButton.setTitleColor(.white, for: .normal)
        settingsButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        settingsButton.addTarget(self, action: #selector(openSettings), for: .touchUpInside)

        deviceLabel.text = deviceSummary()
        deviceLabel.textColor = UIColor(red: 0.557, green: 0.557, blue: 0.576, alpha: 1)
        deviceLabel.font = UIFont.monospacedSystemFont(ofSize: 13, weight: .medium)
        deviceLabel.textAlignment = .center
        deviceLabel.numberOfLines = 1
        deviceLabel.adjustsFontSizeToFitWidth = true

        let deviceCard = glassCard()
        deviceCard.backgroundColor = UIColor(red: 0.051, green: 0.051, blue: 0.059, alpha: 1)
        deviceCard.layer.borderColor = UIColor(red: 0.149, green: 0.149, blue: 0.161, alpha: 1).cgColor
        deviceCard.layer.shadowOpacity = 0
        deviceCard.addSubview(deviceLabel)
        deviceLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            deviceLabel.leadingAnchor.constraint(equalTo: deviceCard.leadingAnchor, constant: 16),
            deviceLabel.trailingAnchor.constraint(equalTo: deviceCard.trailingAnchor, constant: -16),
            deviceLabel.topAnchor.constraint(equalTo: deviceCard.topAnchor, constant: 12),
            deviceLabel.bottomAnchor.constraint(equalTo: deviceCard.bottomAnchor, constant: -12)
        ])

        jailbreakButton.setTitle("Jailbreak", for: .normal)
        jailbreakButton.setTitleColor(.black, for: .normal)
        jailbreakButton.titleLabel?.textColor = .black
        jailbreakButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        jailbreakButton.backgroundColor = .white
        jailbreakButton.layer.cornerRadius = 28
        jailbreakButton.layer.masksToBounds = true
        buttonGradientLayer.colors = [UIColor.white.cgColor]
        jailbreakButton.layer.insertSublayer(buttonGradientLayer, at: 0)

        stageLabel.text = "Ready"
        stageLabel.textColor = UIColor(red: 0.557, green: 0.557, blue: 0.576, alpha: 1)
        stageLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        stageLabel.textAlignment = .center
        stageLabel.numberOfLines = 2

        traceLabel.numberOfLines = 1
        traceLabel.textColor = UIColor(red: 0.557, green: 0.557, blue: 0.576, alpha: 1)
        traceLabel.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        traceLabel.textAlignment = .center
        traceLabel.lineBreakMode = .byTruncatingTail

        configureConsole()

        let tweaksLabel = settingLabel("Enable Tweaks")
        let rootFSLabel = settingLabel("Restore RootFS")
        settingsCard.backgroundColor = .black
        settingsCard.layer.cornerRadius = 16
        settingsCard.layer.borderWidth = 1
        settingsCard.layer.borderColor = UIColor(red: 0.133, green: 0.133, blue: 0.145, alpha: 1).cgColor
        settingsCard.addSubview(tweaksLabel)
        settingsCard.addSubview(rootFSLabel)
        settingsCard.addSubview(tweaksControl)
        settingsCard.addSubview(rootFSControl)
        logButton.isHidden = true
        [tweaksLabel, rootFSLabel, tweaksControl, rootFSControl].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }
        tweaksControl.isOn = true
        rootFSControl.isOn = false
        enableTweaksSwitch.isOn = true
        restoreRootfsSwitch.isOn = false
        logSwitch.isOn = false
        let tweaksAccent = UIColor(white: 0.28, alpha: 1.0)
        tweaksControl.onTintColor = tweaksAccent
        tweaksControl.thumbTintColor = .white
        rootFSControl.onTintColor = UIColor(red: 1.0, green: 0.271, blue: 0.227, alpha: 1)
        rootFSControl.thumbTintColor = .white
        NSLayoutConstraint.activate([
            tweaksLabel.leadingAnchor.constraint(equalTo: settingsCard.leadingAnchor, constant: 18),
            tweaksLabel.topAnchor.constraint(equalTo: settingsCard.topAnchor, constant: 14),
            rootFSLabel.leadingAnchor.constraint(equalTo: settingsCard.leadingAnchor, constant: 18),
            rootFSLabel.topAnchor.constraint(equalTo: tweaksLabel.bottomAnchor, constant: 16),
            tweaksControl.trailingAnchor.constraint(equalTo: settingsCard.trailingAnchor, constant: -20),
            tweaksControl.centerYAnchor.constraint(equalTo: tweaksLabel.centerYAnchor),
            rootFSControl.trailingAnchor.constraint(equalTo: settingsCard.trailingAnchor, constant: -20),
            rootFSControl.centerYAnchor.constraint(equalTo: rootFSLabel.centerYAnchor),
            settingsCard.heightAnchor.constraint(equalToConstant: 108)
        ])
        rootFSControl.addTarget(self, action: #selector(restoreRootFSChanged), for: .valueChanged)
        consoleLines = ["[Amfetamine] Ready on \(deviceSummary())"]
        consoleTextView.text = consoleLines[0]
        consoleCard.isHidden = !UserDefaults.standard.bool(forKey: "amfetamine_show_console")

        [titleLabel, settingsButton, deviceCard, consoleCard, jailbreakButton, stageLabel, traceLabel, settingsCard].forEach {
            view.addSubview($0)
            $0.translatesAutoresizingMaskIntoConstraints = false
        }
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 36),
            settingsButton.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            settingsButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            settingsButton.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.leadingAnchor),
            deviceCard.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            deviceCard.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            deviceCard.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 16),
            consoleCard.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            consoleCard.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            consoleCard.topAnchor.constraint(equalTo: deviceCard.bottomAnchor, constant: 14),
            consoleCard.heightAnchor.constraint(equalToConstant: 168),
            jailbreakButton.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            jailbreakButton.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            jailbreakButton.topAnchor.constraint(equalTo: consoleCard.bottomAnchor, constant: 28),
            jailbreakButton.heightAnchor.constraint(equalToConstant: 56),
            stageLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            stageLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            stageLabel.topAnchor.constraint(equalTo: jailbreakButton.bottomAnchor, constant: 14),
            traceLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            traceLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            traceLabel.topAnchor.constraint(equalTo: stageLabel.bottomAnchor, constant: 8),
            traceLabel.heightAnchor.constraint(equalToConstant: 18),
            settingsCard.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            settingsCard.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            settingsCard.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20)
        ])
    }

    private func configureConsole() {
        consoleCard.layer.cornerRadius = 12
        consoleCard.layer.borderWidth = 1
        consoleCard.layer.borderColor = UIColor(red: 0.133, green: 0.133, blue: 0.145, alpha: 1).cgColor
        consoleCard.backgroundColor = UIColor(red: 0.039, green: 0.039, blue: 0.047, alpha: 1)
        consoleCard.clipsToBounds = true

        consoleTitle.text = "CONSOLE"
        consoleTitle.textColor = UIColor(red: 0.82, green: 0.82, blue: 0.84, alpha: 1)
        consoleTitle.font = UIFont.monospacedSystemFont(ofSize: 10, weight: .bold)

        consoleDot.backgroundColor = UIColor(red: 0.19, green: 0.82, blue: 0.35, alpha: 1)
        consoleDot.layer.cornerRadius = 4
        consoleDot.layer.shadowColor = consoleDot.backgroundColor?.cgColor
        consoleDot.layer.shadowOpacity = 0.9
        consoleDot.layer.shadowRadius = 5
        consoleDot.layer.shadowOffset = .zero

        consoleTextView.backgroundColor = .clear
        consoleTextView.textColor = UIColor(red: 0.82, green: 0.82, blue: 0.84, alpha: 1)
        consoleTextView.font = UIFont(name: "Menlo-Regular", size: 11.5) ?? UIFont.monospacedSystemFont(ofSize: 11.5, weight: .regular)
        consoleTextView.isEditable = false
        consoleTextView.isSelectable = false
        consoleTextView.isScrollEnabled = true
        consoleTextView.showsVerticalScrollIndicator = false
        consoleTextView.textContainerInset = UIEdgeInsets(top: 4, left: 0, bottom: 4, right: 0)

        [consoleTitle, consoleDot, consoleTextView].forEach {
            consoleCard.contentView.addSubview($0)
            $0.translatesAutoresizingMaskIntoConstraints = false
        }
        NSLayoutConstraint.activate([
            consoleDot.leadingAnchor.constraint(equalTo: consoleCard.contentView.leadingAnchor, constant: 16),
            consoleDot.topAnchor.constraint(equalTo: consoleCard.contentView.topAnchor, constant: 14),
            consoleDot.widthAnchor.constraint(equalToConstant: 8),
            consoleDot.heightAnchor.constraint(equalToConstant: 8),
            consoleTitle.leadingAnchor.constraint(equalTo: consoleDot.trailingAnchor, constant: 8),
            consoleTitle.centerYAnchor.constraint(equalTo: consoleDot.centerYAnchor),
            consoleTextView.leadingAnchor.constraint(equalTo: consoleCard.contentView.leadingAnchor, constant: 14),
            consoleTextView.trailingAnchor.constraint(equalTo: consoleCard.contentView.trailingAnchor, constant: -14),
            consoleTextView.topAnchor.constraint(equalTo: consoleTitle.bottomAnchor, constant: 8),
            consoleTextView.bottomAnchor.constraint(equalTo: consoleCard.contentView.bottomAnchor, constant: -8)
        ])
    }

    private func glassCard() -> UIView {
        let card = UIView()
        card.backgroundColor = UIColor.white.withAlphaComponent(0.09)
        card.layer.cornerRadius = 16
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor.white.withAlphaComponent(0.14).cgColor
        return card
    }

    private func settingLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.textColor = .white
        label.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        return label
    }

    private func setButtonAppearance(background: UIColor, titleColor: UIColor) {
        jailbreakButton.backgroundColor = background
        jailbreakButton.setTitleColor(titleColor, for: .normal)
        jailbreakButton.titleLabel?.textColor = titleColor
        buttonGradientLayer.colors = [background.cgColor]
        buttonGradientLayer.frame = jailbreakButton.bounds
    }

    private func deviceSummary() -> String {
        var machine = utsname()
        uname(&machine)
        let machineName = withUnsafePointer(to: &machine.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(cString: $0)
            }
        }
        let model = machineName.isEmpty ? UIDevice.current.model : machineName
        let version = UIDevice.current.systemVersion
        return "\(model) • iOS \(version) • arm64e"
    }

    @objc private func restoreRootFSChanged() {
        restoreRootfsSwitch.isOn = rootFSControl.isOn
        stageLabel.text = rootFSControl.isOn ? "Restore RootFS enabled" : "Ready"
    }

    @objc private func openSettings() {
        let alert = UIAlertController(title: "Settings", message: "Amfetamine v3.0.1\nDeveloper: \(developerDiscordHandle)", preferredStyle: .actionSheet)
        let consoleTitle = UserDefaults.standard.bool(forKey: "amfetamine_show_console") ? "Hide Console Logs" : "Show Console Logs"
        alert.addAction(UIAlertAction(title: consoleTitle, style: .default) { _ in
            let shown = !UserDefaults.standard.bool(forKey: "amfetamine_show_console")
            UserDefaults.standard.set(shown, forKey: "amfetamine_show_console")
            self.consoleCard.isHidden = !shown
        })
        alert.addAction(UIAlertAction(title: "Export Diagnostic Logs", style: .default) { _ in
            self.presentDiagnosticShare()
        })
        alert.addAction(UIAlertAction(title: "Copy Developer Handle", style: .default) { _ in
            UIPasteboard.general.string = self.developerDiscordHandle
        })
        alert.addAction(UIAlertAction(title: "Thanks to staturnz / Amethyst", style: .default, handler: nil))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if let popover = alert.popoverPresentationController {
            popover.sourceView = settingsButton
            popover.sourceRect = settingsButton.bounds
        }
        present(alert, animated: true)
    }

    private func diagnosticURL() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("amfetamine-diagnostic.txt")
        let machine = deviceSummary()
        let lastStage = stageLabel.text ?? "Unknown"
        let log = consoleLines.joined(separator: "\n")
        let text = "Amfetamine v3.0.1\nDevice: \(machine)\nLast stage: \(lastStage)\n\nFull log:\n\(log)\n"
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private func presentDiagnosticShare() {
        guard let url = diagnosticURL() else { return }
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let popover = activity.popoverPresentationController {
            popover.sourceView = settingsButton
            popover.sourceRect = settingsButton.bounds
        }
        present(activity, animated: true)
    }

    private func detectInterruptedJailbreak() {
        guard UserDefaults.standard.bool(forKey: "amfetamine_jb_in_progress") else { return }
        UserDefaults.standard.set(false, forKey: "amfetamine_jb_in_progress")
        displayTraceStep("Warning: previous jailbreak attempt may have panicked the device")
        showAlert("Jailbreak Interrupted", "The previous attempt did not complete. Film the next attempt with another phone and send the video to Discord for diagnosis.", sync: false)
    }

    private func showCelebration() {
        let emitter = CAEmitterCell()
        emitter.birthRate = 55
        emitter.lifetime = 3.5
        emitter.velocity = 180
        emitter.velocityRange = 70
        emitter.emissionLongitude = .pi
        emitter.emissionRange = .pi / 2
        emitter.spin = 3
        emitter.spinRange = 6
        emitter.scale = 0.05
        emitter.scaleRange = 0.04
        emitter.contents = UIImage(systemName: "circle.fill")?.withTintColor(.white, renderingMode: .alwaysOriginal).cgImage
        celebrationEmitter.emitterCells = [emitter]
        celebrationEmitter.emitterPosition = CGPoint(x: view.bounds.midX, y: -10)
        celebrationEmitter.emitterShape = .line
        celebrationEmitter.emitterSize = CGSize(width: view.bounds.width, height: 1)
        view.layer.addSublayer(celebrationEmitter)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            self.celebrationEmitter.birthRate = 0
            self.celebrationEmitter.removeFromSuperlayer()
        }
    }

    @objc private func openTraceLog() {
        performSegue(withIdentifier: "logSegue", sender: logButton)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        view.backgroundColor = .black
        backgroundGradientLayer.frame = view.bounds
        view.layer.insertSublayer(backgroundGradientLayer, at: 0)
        buttonGradientLayer.frame = jailbreakButton.bounds
        buttonGradientLayer.cornerRadius = jailbreakButton.bounds.height / 2
        jailbreakButton.layer.cornerRadius = jailbreakButton.bounds.height / 2
    }

    fileprivate func displayTraceStep(_ msg: String) {
        NSLog("[Amfetamine] %@", msg)
        DispatchQueue.main.async {
            self.stageLabel.text = msg
            self.traceLabel.text = msg
            self.traceLabel.isHidden = false
            self.consoleLines.append(msg)
            if self.consoleLines.count > 6 {
                self.consoleLines.removeFirst(self.consoleLines.count - 6)
            }
            self.consoleTextView.text = self.consoleLines.joined(separator: "\n")
            if !self.consoleTextView.text.isEmpty {
                let end = NSRange(location: self.consoleTextView.text.count - 1, length: 1)
                self.consoleTextView.scrollRangeToVisible(end)
            }
            self.traceLabel.setNeedsLayout()
            self.traceLabel.layoutIfNeeded()
        }
    }

    func traceStep(_ msg: String) {
        msg.withCString { trace_log($0) }
        appendAmfetamineTrace(msg)
        displayTraceStep(msg)
    }

    func showAlert(_ title: String, _ message: String, sync: Bool, callback: (() -> Void)? = nil, yesNo: Bool = false, noButtonText: String? = nil) {
        let sem = DispatchSemaphore(value: 0)
        DispatchQueue.main.async {
            let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alertController.addAction(UIAlertAction(title: yesNo ? "Yes" : "OK", style: .default) { _ in
                if let callback = callback {
                    callback()
                }
                if sync {
                    sem.signal()
                }
            })
            if yesNo {
                alertController.addAction(UIAlertAction(title: noButtonText ?? "No", style: .default) { _ in
                    if sync {
                        sem.signal()
                    }
                })
            }
            (self.presentedViewController ?? self).present(alertController, animated: true, completion: nil)
        }
        if sync {
            sem.wait()
        }
    }
    
    @IBAction func jailbreak() {
        UserDefaults.standard.set(true, forKey: "amfetamine_jb_in_progress")
        jailbreakButton?.isEnabled = false
        containerView.isUserInteractionEnabled = false
        UIApplication.shared.isIdleTimerDisabled = true

        if self.logSwitch.isOn {
            UIView.animate(withDuration: 0.5) {
                self.containerView.alpha = 0.3
            }
            self.performSegue(withIdentifier: "logSegue", sender: self.jailbreakButton)
        } else {
            UIView.animate(withDuration: 0.5) {
                self.containerView.alpha = 0.5
            }
        }
        self.jailbreakButton.setTitle("Exploiting Kernel...", for: .normal)
        self.setButtonAppearance(background: UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1), titleColor: .white)
        self.jailbreakButton.setProgress(0.33, animated: true)
        
        enableTweaksSwitch.isOn = tweaksControl.isOn
        restoreRootfsSwitch.isOn = rootFSControl.isOn
        let enableTweaks = self.enableTweaksSwitch.isOn
        let restoreRootFs = self.restoreRootfsSwitch.isOn
        let generator = NonceManager.shared.currentValue
        #if targetEnvironment(simulator)
        let simulateJailbreak = true
        #else
        let simulateJailbreak = false
        #endif

        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            DispatchQueue.global(qos: .userInteractive).async {
                usleep(500 * 1000)

                if simulateJailbreak {
                    sleep(1)
                    DispatchQueue.main.async {
                        self.jailbreakButton.setTitle("Bypassing PPL...", for: .normal)
                        self.jailbreakButton.setProgress(0.4, animated: true)
                    }
                    var outStream = StandardOutputStream.shared
                    var errStream = StandardErrorOutputStream.shared
                    print("Testing log", to: &outStream)
                    print("Testing stderr", to: &errStream)

                    sleep(2)
                    DispatchQueue.main.async {
                        self.jailbreakButton.setTitle("Remounting RootFS...", for: .normal)
                        self.jailbreakButton.setProgress(0.8, animated: true)
                    }
                    print("Testing log2", to: &outStream)
                    print("Testing stderr2", to: &errStream)

                    sleep(1)
                    DispatchQueue.main.async {
                        self.jailbreakButton.setTitle("Jailbroken", for: .normal)
                        self.jailbreakButton.setProgress(1.0, animated: true)
                    }
                    print("Testing log3", to: &outStream)
                    print("Testing stderr3", to: &errStream)

                    self.showAlert("Test alert", "Testing an alert message", sync: true)
                    print("Alert done")

                    return
                }

                var hasKernelRw = false
                var any_proc = UInt64(0)

                let selectedExploit = ExploitManager.shared.chosenExploit
                self.traceStep("1. Starting exploit: \(selectedExploit.prefName)")
                NSLog("[Amfetamine] Jailbreak started; selected exploit: %@", selectedExploit.prefName)
                switch selectedExploit {
                case .cicutaVirosa:
                    NSLog("[Amfetamine] Starting cicuta_virosa")
                    let ret = cicuta_virosa()
                    hasKernelRw = ret == 0
                    if hasKernelRw { any_proc = our_proc_kAddr }
                case .hemlock:
                    NSLog("[Amfetamine] Starting Hemlock")
                    LogStream.shared.pause()
                    let ret = hemlock_start_krw()
                    LogStream.shared.resume()
                    if ret == 0 {
                        NSLog("[Amfetamine] Hemlock returned success")
                        any_proc = hemlock_self_proc()
                        hasKernelRw = any_proc != 0 && isKernRwReady()
                        if !hasKernelRw {
                            NSLog("[Amfetamine] Hemlock primitive initialization incomplete; cleaning up before KFD fallback")
                            hemlock_abort_krw()
                        }
                    } else {
                        NSLog("[Amfetamine] Hemlock failed with status %d", ret)
                    }
                    if !hasKernelRw {
                        NSLog("[Amfetamine] Falling back to KFD physpuppet")
                        LogStream.shared.pause()
                        let fallback = do_kopen(0x800, 0x0, 0x2, 0x2)
                        LogStream.shared.resume()
                        if fallback != 0 {
                            any_proc = our_proc_kAddr
                            hasKernelRw = true
                            NSLog("[Amfetamine] KFD physpuppet fallback succeeded")
                        } else {
                            NSLog("[Amfetamine] KFD physpuppet fallback failed")
                        }
                    }
                case .kfdPhysPuppet:
                    NSLog("[Amfetamine] Starting KFD physpuppet")
                    LogStream.shared.pause()
                    let ret = do_kopen(0x800, 0x0, 0x2, 0x2)
                    LogStream.shared.resume()
                    hasKernelRw = ret != 0
                    if hasKernelRw {
                        NSLog("[Amfetamine] KFD physpuppet succeeded")
                        any_proc = our_proc_kAddr
                    } else {
                        NSLog("[Amfetamine] KFD physpuppet failed")
                    }
                case .kfdSmith:
                    NSLog("[Amfetamine] Starting KFD smith")
                    LogStream.shared.pause()
                    let ret = do_kopen(0x800, 0x1, 0x2, 0x2)
                    LogStream.shared.resume()
                    hasKernelRw = ret != 0
                    if hasKernelRw {
                        NSLog("[Amfetamine] KFD smith succeeded")
                        any_proc = our_proc_kAddr
                    } else {
                        NSLog("[Amfetamine] KFD smith failed")
                    }
                default:
                    NSLog("[Amfetamine] Unsupported exploit selection: %@", selectedExploit.prefName)
                }
                guard hasKernelRw else {
                    NSLog("[Amfetamine] Jailbreak stopped: no kernel read/write primitive")
                    DispatchQueue.main.async {
                        self.stageLabel.text = "Kernel exploit failed"
                        self.jailbreakButton.setTitle("Exploit Failed", for: .normal)
                        self.jailbreakButton.setProgress(0, animated: true)
                        self.jailbreakButton.isEnabled = true
                        self.containerView.isUserInteractionEnabled = true
                        UIApplication.shared.isIdleTimerDisabled = false
                        self.showAlert("Jailbreak Failed", "The selected exploit and fallback could not obtain kernel access. Check the device log for details.", sync: false)
                    }
                    return
                }

                NSLog("[Amfetamine] Kernel read/write ready; starting post-exploit")
                DispatchQueue.main.async {
                    self.jailbreakButton.setTitle("Bypassing PPL...", for: .normal)
                    self.jailbreakButton.setProgress(0.66, animated: true)
                }
                let electra = Electra(ui: self,
                                      any_proc: any_proc,
                                      kernel_proc_hint: selectedExploit == .hemlock ? hemlock_kernel_proc() : 0,
                                      kernel_slide_hint: selectedExploit == .hemlock ? hemlock_kernel_slide() : 0,
                                      enable_tweaks: enableTweaks,
                                      restore_rootfs: restoreRootFs,
                                      nonce: generator)
                self.electra = electra
                NSLog("[Amfetamine] Entering Electra post-exploit")
                let err = electra.jailbreak()
                NSLog("[Amfetamine] Electra post-exploit finished with status: %@", String(describing: err))

                DispatchQueue.main.async {
                    self.stageLabel.text = err == .ERR_NOERR ? "Ready for use" : "Post-exploit failed"
                    self.jailbreakButton.setProgress(err == .ERR_NOERR ? 1.0 : 0, animated: true)
                    if err != .ERR_NOERR {
                        self.jailbreakButton.setTitle("Jailbreak Failed", for: .normal)
                        self.setButtonAppearance(background: UIColor(red: 1.0, green: 0.271, blue: 0.227, alpha: 1), titleColor: .white)
                        self.jailbreakButton.isEnabled = true
                        self.containerView.isUserInteractionEnabled = true
                        UIApplication.shared.isIdleTimerDisabled = false
                        self.showAlert("Jailbreak Failed", "\(String(describing: err))", sync: false)
                    } else {
                        self.jailbreakButton.setTitle("Jailbroken", for: .normal)
                        self.setButtonAppearance(background: UIColor(red: 0.188, green: 0.82, blue: 0.345, alpha: 1), titleColor: .black)
                        UserDefaults.standard.set(false, forKey: "amfetamine_jb_in_progress")
                        UserDefaults.standard.set(true, forKey: "amfetamine_celebrate_pending")
                    }
                }
            }
        }
    }

    func popCurrentView(animated: Bool) {
        guard let currentView = currentView,
            !currentView.isRootView else {
            return
        }
        let scrollView: UIScrollView = self.scrollView
        if !animated {
            currentView.isHidden = true
            scrollView.contentSize = CGSize(width: currentView.parentView.frame.maxX, height: scrollView.contentSize.height)
        } else {
            scrollAnimationClosures.append {
                currentView.parentView.viewShown()
                currentView.isHidden = true
                scrollView.contentSize = CGSize(width: currentView.parentView.frame.maxX, height: scrollView.contentSize.height)
            }
        }
        self.currentView = currentView.parentView
        scrollView.scrollRectToVisible(currentView.parentView.frame, animated: animated)
        
        if !currentView.parentView.isRootView {
            self.resetPopTimer()
        }
    }
    
    func resetPopTimer() {
        self.popClosure?.cancel()
        let popClosure = DispatchWorkItem {
            self.popCurrentView(animated: true)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: popClosure)
        self.popClosure = popClosure
    }
    
    func cancelPopTimer() {
        self.popClosure?.cancel()
        self.popClosure = nil
    }
    

    @IBAction func showPanel(button: PanelButton) {
        let userInteractionEnabled = scrollView.isUserInteractionEnabled
        scrollView.isUserInteractionEnabled = false
        
        button.childPanel.isHidden = false
        self.currentView = button.childPanel
        
        scrollAnimationClosures.append {
            button.childPanel.viewShown()
            self.scrollView.isUserInteractionEnabled = userInteractionEnabled
        }
        
        scrollView.contentSize = CGSize(width: button.childPanel.frame.maxX, height: scrollView.contentSize.height)
        scrollView.scrollRectToVisible(button.childPanel.frame, animated: true)
        self.resetPopTimer()
    }
    
    @IBAction func themeInfo() {
        self.showAlert("Theme Copyright Info", ThemesManager.shared.currentTheme.copyrightString, sync: false)
    }
    
    @IBAction func openDiscord(){
        UIApplication.shared.open(URL(string: "https://github.com/amfetamine/amfetamine/discussions")!, options: [:], completionHandler: nil)
    }
    
    @IBAction func photoLibrary(_ sender: Any?) {
        themeImagePicker.pickerController.sourceType = .photoLibrary
        themeImagePicker.presentationController.present(themeImagePicker.pickerController, animated: true)
        cancelPopTimer()
    }
    
    @objc public func showColourPicker(_ notification: NSNotification) {
        cancelPopTimer()
        if let dict = notification.userInfo as NSDictionary? {
            if let key = dict["default"] as? String {
                activeColourDefault = key
            } else {
                NSLog("[Amfetamine] Colour picker notification did not include a default key")
                return
            }
        }
        navigationController?.present(colorPickerViewController, animated: true)
    }
}

extension ViewController: UIScrollViewDelegate {
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        let animationClosures = scrollAnimationClosures
        scrollAnimationClosures = []
        for closure in animationClosures {
            closure()
        }
    }
    
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        self.cancelPopTimer()
    }
    
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        var popCount = 0
        guard var view = self.currentView else {
            return
        }
        while view.frame.minX != self.scrollView.contentOffset.x {
            guard view.frame.minX > self.scrollView.contentOffset.x else {
                NSLog("[Amfetamine] Ignoring unexpected scroll position")
                self.resetPopTimer()
                return
            }
            popCount += 1
            view = view.parentView
        }
        
        for _ in 0..<popCount {
            self.popCurrentView(animated: false)
        }
        
        self.resetPopTimer()
    }
}

extension ViewController {
    func bindToKeyboard() {
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillChange(notification:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }
    
    func unbindKeyboard() {
        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }
    
    @objc
    func keyboardWillChange(notification: Notification) {
        /*guard let userInfo = notification.userInfo,
            let duration = userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double,
            let curve = userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt,
            let curFrame = (userInfo[UIResponder.keyboardFrameBeginUserInfoKey] as? NSValue)?.cgRectValue,
            let targetFrame = (userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else {
            return
        }
        self.view.layoutIfNeeded()
        let deltaY = (targetFrame.origin.y - curFrame.origin.y
        self.containerViewYConstraint.constant += deltaY
        UIView.animateKeyframes(withDuration: duration, delay: 0.00, options: UIView.KeyframeAnimationOptions(rawValue: curve), animations: {
            self.view.layoutIfNeeded()
        }, completion: nil)*/
    }
}

extension ViewController: ThemeImagePickerDelegate {
    func didSelect(image: UIImage?) {
        resetPopTimer()
        guard let image = image,
              let data = image.pngData() else { return }
        do {
            try data.write(to: ThemesManager.customImageDirectory, options: .atomic)
            self.updateTheme()
        } catch {
            print("Confusion")
        }
    }
}

extension ViewController: UIColorPickerViewControllerDelegate {
    func colorPickerViewControllerDidSelectColor(_ viewController: UIColorPickerViewController) {
        UserDefaults.standard.set(viewController.selectedColor, forKey: activeColourDefault)
        NotificationCenter.default.post(name: ThemesManager.themeChangeNotification, object: nil)
    }
    func colorPickerViewControllerDidFinish(_ viewController: UIColorPickerViewController) {
        resetPopTimer()
    }
}

func isJailbroken() -> Bool {
    var flags = UInt32()
    let CS_OPS_STATUS = UInt32(0)
    csops(getpid(), CS_OPS_STATUS, &flags, 0)
    if flags & Consts.shared.CS_PLATFORM_BINARY != 0 {
        return true
    }
    
    let imageCount = _dyld_image_count()
    for i in 0..<imageCount {
        if let cName = _dyld_get_image_name(i) {
            let name = String(cString: cName)
            if name == "/usr/lib/pspawn_payload-stg2.dylib" {
                return true
            }
        }
    }
    return false
}
