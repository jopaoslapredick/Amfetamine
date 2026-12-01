//
//  ThemesManager.swift
//  Odyssey
//
//  Created by CoolStar on 7/6/20.
//  Copyright © 2020 coolstar. All rights reserved.
//

import UIKit

class ThemesManager {
    static let shared = ThemesManager()
    static let themeChangeNotification = NSNotification.Name("ThemeChangeNotification")
    
    public static var customImageDirectory: URL = {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CustomImage")
            .appendingPathExtension("png")
    }()
    
    private let themes: [String: Theme] = [
        "reiCyber": Theme(colorViewBackgrounds: [
            .init(baseColour: UIColor(red: 5/255, green: 10/255, blue: 30/255, alpha: 1), linearGradients: [
                .init(colours: [UIColor(red: 20/255, green: 75/255, blue: 150/255, alpha: 1), UIColor(red: 30/255, green: 225/255, blue: 235/255, alpha: 1)], angle: 35)
            ], overlayImage: nil)
        ], backgroundImage: nil, backgroundOverlay: UIColor(white: 0, alpha: 0.08), progressGradientColors: [UIColor(red: 45/255, green: 220/255, blue: 255/255, alpha: 1), UIColor(red: 90/255, green: 100/255, blue: 255/255, alpha: 1)], enableBlur: true),
        "midnightAcid": Theme(colorViewBackgrounds: [
            .init(baseColour: UIColor(red: 10/255, green: 4/255, blue: 20/255, alpha: 1), linearGradients: [
                .init(colours: [UIColor(red: 45/255, green: 5/255, blue: 85/255, alpha: 1), UIColor(red: 170/255, green: 20/255, blue: 220/255, alpha: 1)], angle: 55)
            ], overlayImage: nil)
        ], backgroundImage: nil, backgroundOverlay: UIColor(white: 0, alpha: 0.12), progressGradientColors: [UIColor(red: 220/255, green: 50/255, blue: 255/255, alpha: 1), UIColor(red: 75/255, green: 220/255, blue: 170/255, alpha: 1)], enableBlur: true),
        "obsidian": Theme(colorViewBackgrounds: [
            .init(baseColour: UIColor(white: 0.025, alpha: 1), linearGradients: [
                .init(colours: [UIColor(white: 0.08, alpha: 1), UIColor(white: 0.22, alpha: 1)], angle: 45)
            ], overlayImage: nil)
        ], backgroundImage: nil, backgroundOverlay: UIColor(white: 0, alpha: 0.05), progressGradientColors: [UIColor(white: 0.9, alpha: 1), UIColor(white: 0.4, alpha: 1)], enableBlur: false),
        "bloodMoon": Theme(colorViewBackgrounds: [
            .init(baseColour: UIColor(red: 18/255, green: 2/255, blue: 8/255, alpha: 1), linearGradients: [
                .init(colours: [UIColor(red: 80/255, green: 8/255, blue: 25/255, alpha: 1), UIColor(red: 185/255, green: 25/255, blue: 55/255, alpha: 1)], angle: 40)
            ], overlayImage: nil)
        ], backgroundImage: nil, backgroundOverlay: UIColor(white: 0, alpha: 0.12), progressGradientColors: [UIColor(red: 255/255, green: 70/255, blue: 80/255, alpha: 1), UIColor(red: 120/255, green: 10/255, blue: 35/255, alpha: 1)], enableBlur: true),
        "custom": Theme(colorViewBackgrounds: [.init(baseColour: .black, linearGradients: [.init(colours: [.black], angle: 0)], overlayImage: nil)], backgroundImage: nil, backgroundCenter: .zero, backgroundOverlay: .clear, enableBlur: false),
        "customColourTheme": Theme(colorViewBackgrounds: [.init(baseColour: .black, linearGradients: [.init(colours: [.black], angle: 0)], overlayImage: nil)], backgroundImage: nil, backgroundOverlay: nil, enableBlur: false)
    ]
    
    public var currentTheme: Theme {
        let currentThemeName = UserDefaults.standard.string(forKey: "theme") ?? "reiCyber"
        return themes[currentThemeName] ?? themes["reiCyber"]!
    }
    
    public var customImage: UIImage? {
        if let imgData = try? Data(contentsOf: ThemesManager.customImageDirectory),
           let image = UIImage(data: imgData) {
            return image
        }

        return nil
    }
    
    public var customThemeBlur: Bool {
        if UserDefaults.standard.string(forKey: "theme") == "custom" {
            return UserDefaults.standard.optionalBool(key: "customThemeBlur", for: true)
        } else if UserDefaults.standard.string(forKey: "theme") == "customColourTheme" {
            return UserDefaults.standard.optionalBool(key: "customColourThemeBlur", for: true)
        } else {
            return true
        }
    }

    public var customColourBackground: [AnimatingColourView.GradientBackground] {
        let baseColour = UserDefaults.standard.color(forKey: "customBaseColour") ?? .black
        let gradientColour1 = UserDefaults.standard.color(forKey: "customColourOne") ?? UIColor(red: 210/255, green: 135/255, blue: 244/255, alpha: 1)
        let gradientColour2 = UserDefaults.standard.color(forKey: "customColourTwo") ?? UIColor(red: 247/255, green: 107/255, blue: 28/255, alpha: 1)
        
        return [.init(baseColour: baseColour, linearGradients: [
            .init(colours: [gradientColour1, gradientColour2], angle: 47)
        ], overlayImage: nil)]
    }
    
    init() {
        if UserDefaults.standard.string(forKey: "theme") == nil {
            UserDefaults.standard.set("reiCyber", forKey: "theme")
        }
    }
}

extension UserDefaults {

    func color(forKey key: String) -> UIColor? {

        guard let colorData = data(forKey: key) else { return nil }

        do {
            return try NSKeyedUnarchiver.unarchivedObject(ofClass: UIColor.self, from: colorData)
        } catch let error {
            print("color error \(error.localizedDescription)")
            return nil
        }

    }

    func set(_ value: UIColor?, forKey key: String) {
        guard let color = value else { return }
        do {
            let data = try NSKeyedArchiver.archivedData(withRootObject: color, requiringSecureCoding: false)
            set(data, forKey: key)
        } catch let error {
            print("error color key data not saved \(error.localizedDescription)")
        }
    }
    
    func optionalBool(key: String, for defaultValue: Bool = false) -> Bool {
        if data(forKey: key) != nil {
            return bool(forKey: key)
        }
        return defaultValue
    }

}
