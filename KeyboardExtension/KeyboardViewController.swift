import UIKit

/// "말문" 표현 키보드 — 뜻을 보고 탭하면 배우는 언어 문장이 입력된다.
class KeyboardViewController: UIInputViewController {

    enum Filter: Int { case all, positive, negative, slang }

    /// 표현 또는 슬랭 — 같은 셀에서 통합 렌더링
    enum Item {
        case phrase(MyPhrase)
        case slang(SlangPair)

        var korean: String {
            switch self {
            case .phrase(let p): return p.korean
            case .slang(let s): return s.korean
            }
        }
        var indonesian: String {
            switch self {
            case .phrase(let p): return p.indonesian
            case .slang(let s): return s.indonesian
            }
        }
        var sub: String? {
            switch self {
            case .phrase: return nil
            case .slang(let s): return s.note
            }
        }
        var polarity: Polarity {
            switch self {
            case .phrase(let p): return p.polarity
            case .slang: return .neutral
            }
        }
        var isSlang: Bool {
            if case .slang = self { return true }
            return false
        }
        /// 색으로 나타내는 분류의 이름 (보통 표현은 없음)
        var categoryName: String? {
            if isSlang { return String(localized: "슬랭") }
            switch polarity {
            case .positive: return String(localized: "긍정")
            case .negative: return String(localized: "부정")
            case .neutral: return nil
            }
        }
    }

    private var items: [Item] = []
    private var filtered: [Item] = []
    private var currentFilter: Filter = .all
    private var direction: InputDirection = .kor2ind
    private var directionButton: UIButton!

    private var collectionView: UICollectionView!
    private let topBar = UIStackView()
    private let bottomBar = UIStackView()
    private let emptyLabel = UILabel()
    private var nextKeyboardButton: UIButton!
    private var backspaceButton: UIButton!

    // 길게 눌러 백스페이스 반복용
    private var backspaceTimer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        direction = KeyboardSettings.inputDirection
        if directionButton != nil {
            styleDirectionButton(directionButton)
        }
        loadPhrases()
    }

    override func textWillChange(_ textInput: UITextInput?) {}
    override func textDidChange(_ textInput: UITextInput?) {
        let proxy = textDocumentProxy
        let isDark = (proxy.keyboardAppearance == .dark)
        applyAppearance(dark: isDark)
    }

    /// 키보드 바탕·버튼 색. 시스템 다크 모드와 어두운 키보드 모두 따라간다.
    private static let keyboardBackground = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.12, alpha: 1) : UIColor(white: 0.96, alpha: 1) }
    private static let keyBackground = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.30, alpha: 1) : UIColor(white: 1, alpha: 0.85) }

    /// '더 큰 텍스트'에 맞춰 키우되, 높이가 정해진 키보드라 1.3배까지만 (바탕이 본문 크기 17pt 라 22pt 까지)
    static func scaledFont(_ size: CGFloat, weight: UIFont.Weight, style: UIFont.TextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: style).scaledFont(for: .systemFont(ofSize: size, weight: weight), maximumPointSize: size * 1.3)
    }

    // MARK: - UI

    private func setupViews() {
        view.backgroundColor = Self.keyboardBackground

        // 상단 필터 바
        topBar.axis = .horizontal
        topBar.alignment = .center
        topBar.distribution = .fill
        topBar.spacing = 8
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.layoutMargins = UIEdgeInsets(top: 4, left: 12, bottom: 4, right: 12)
        topBar.isLayoutMarginsRelativeArrangement = true

        directionButton = makeDirectionButton()

        let filterStack = UIStackView()
        filterStack.axis = .horizontal
        filterStack.spacing = 6
        filterStack.distribution = .fill
        filterStack.alignment = .center
        filterStack.addArrangedSubview(makeFilterButton(title: String(localized: "전체"), filter: .all))
        filterStack.addArrangedSubview(makeFilterButton(title: String(localized: "긍정"), filter: .positive))
        filterStack.addArrangedSubview(makeFilterButton(title: String(localized: "부정"), filter: .negative))
        // 슬랭은 한국어 화면 + 인도네시아어 학습일 때만
        if SlangPair.isAvailable {
            filterStack.addArrangedSubview(makeFilterButton(title: String(localized: "슬랭"), filter: .slang))
        }

        // 글자가 본문 크기라 긴 언어에서는 분류 단추가 한 줄에 다 들어가지 않는다. 줄이지 않고 옆으로 민다
        let filterScroll = UIScrollView()
        filterScroll.showsHorizontalScrollIndicator = false
        filterScroll.alwaysBounceHorizontal = false
        filterStack.translatesAutoresizingMaskIntoConstraints = false
        filterScroll.addSubview(filterStack)
        let hugFilters = filterScroll.widthAnchor.constraint(equalTo: filterStack.widthAnchor)
        hugFilters.priority = .defaultHigh
        NSLayoutConstraint.activate([
            filterStack.leadingAnchor.constraint(equalTo: filterScroll.contentLayoutGuide.leadingAnchor),
            filterStack.trailingAnchor.constraint(equalTo: filterScroll.contentLayoutGuide.trailingAnchor),
            filterStack.topAnchor.constraint(equalTo: filterScroll.contentLayoutGuide.topAnchor),
            filterStack.bottomAnchor.constraint(equalTo: filterScroll.contentLayoutGuide.bottomAnchor),
            filterStack.heightAnchor.constraint(equalTo: filterScroll.frameLayoutGuide.heightAnchor),
            hugFilters,
        ])

        topBar.addArrangedSubview(directionButton)
        topBar.addArrangedSubview(UIView())
        topBar.addArrangedSubview(filterScroll)
        view.addSubview(topBar)

        // 표현 그리드 (Flow Layout, 자동 크기)
        let layout = UICollectionViewFlowLayout()
        layout.estimatedItemSize = UICollectionViewFlowLayout.automaticSize
        layout.minimumInteritemSpacing = 6
        layout.minimumLineSpacing = 6
        layout.sectionInset = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.register(ChipCell.self, forCellWithReuseIdentifier: "chip")
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.backgroundColor = .clear
        collectionView.alwaysBounceVertical = true
        collectionView.contentInsetAdjustmentBehavior = .never
        view.addSubview(collectionView)

        // 빈 상태 라벨
        emptyLabel.text = String(localized: "메인 앱에서 표현을 먼저 저장해주세요")
        emptyLabel.font = Self.scaledFont(17, weight: .regular, style: .body)
        emptyLabel.adjustsFontForContentSizeCategory = true
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyLabel.isHidden = true
        view.addSubview(emptyLabel)

        // 하단 바 (다음 키보드 + 백스페이스)
        bottomBar.axis = .horizontal
        bottomBar.alignment = .center
        bottomBar.distribution = .fill
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.layoutMargins = UIEdgeInsets(top: 3, left: 12, bottom: 3, right: 12)
        bottomBar.isLayoutMarginsRelativeArrangement = true

        nextKeyboardButton = makeBarButton(systemName: "globe")
        nextKeyboardButton.accessibilityLabel = String(localized: "다음 키보드")
        nextKeyboardButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)

        backspaceButton = makeBarButton(systemName: "delete.backward")
        backspaceButton.accessibilityLabel = String(localized: "지우기")
        backspaceButton.addTarget(self, action: #selector(didTapBackspace), for: .touchUpInside)
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(didLongPressBackspace(_:)))
        longPress.minimumPressDuration = 0.4
        backspaceButton.addGestureRecognizer(longPress)

        bottomBar.addArrangedSubview(nextKeyboardButton)
        bottomBar.addArrangedSubview(UIView())
        bottomBar.addArrangedSubview(backspaceButton)
        view.addSubview(bottomBar)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 44),

            collectionView.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: bottomBar.topAnchor),

            emptyLabel.centerXAnchor.constraint(equalTo: collectionView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: collectionView.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bottomBar.heightAnchor.constraint(equalToConstant: 44),
        ])

        // 키보드 전체 높이 (선택). 너무 길면 host app 컨텐츠가 가려짐.
        // 글자를 본문 크기(17pt)로 올리며 칩이 46 → 54pt 로 커졌다. 아래 줄을 4pt 줄이고 전체를 20pt 만 늘려 세 줄 반이 보이게 한다
        view.heightAnchor.constraint(equalToConstant: 310).isActive = true
    }

    private func makeFilterButton(title: String, filter: Filter) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10)
        config.title = title
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var out = incoming
            out.font = KeyboardViewController.scaledFont(17, weight: .semibold, style: .body)
            return out
        }
        let b = UIButton(configuration: config)
        b.tag = filter.rawValue
        b.addTarget(self, action: #selector(didTapFilter(_:)), for: .touchUpInside)
        b.setContentHuggingPriority(.required, for: .horizontal)
        b.setContentCompressionResistancePriority(.required, for: .horizontal)
        styleFilterButton(b, selected: filter == currentFilter)
        return b
    }

    private func styleFilterButton(_ b: UIButton, selected: Bool) {
        guard var config = b.configuration else { return }
        let filter = Filter(rawValue: b.tag) ?? .all
        let color = ChipPalette.filterColor(filter)
        if selected {
            config.baseBackgroundColor = color
            config.baseForegroundColor = .white
            config.background.strokeColor = .clear
            config.background.strokeWidth = 0
        } else {
            // 비선택 — 옅은 카테고리 컬러로 미리보기
            config.baseBackgroundColor = color.withAlphaComponent(0.14)
            config.baseForegroundColor = color
            config.background.strokeColor = color.withAlphaComponent(0.35)
            config.background.strokeWidth = 0.7
        }
        b.configuration = config
        // 고른 필터는 색만이 아니라 VoiceOver 에도 '선택됨'으로 알린다
        b.accessibilityTraits = selected ? [.button, .selected] : .button
    }

    private func makeDirectionButton() -> UIButton {
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 5, leading: 9, bottom: 5, trailing: 9)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var out = incoming
            out.font = KeyboardViewController.scaledFont(17, weight: .bold, style: .body)
            return out
        }
        config.image = UIImage(systemName: "arrow.left.arrow.right",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 9, weight: .bold))
        config.imagePadding = 4
        let b = UIButton(configuration: config)
        b.setContentHuggingPriority(.required, for: .horizontal)
        b.setContentCompressionResistancePriority(.required, for: .horizontal)
        b.addTarget(self, action: #selector(didTapDirection), for: .touchUpInside)
        // 음성 명령: 보이는 글자가 국기라 부를 이름을 따로 둔다
        b.accessibilityUserInputLabels = [String(localized: "입력 방향")]
        styleDirectionButton(b)
        return b
    }

    private func styleDirectionButton(_ b: UIButton) {
        guard var config = b.configuration else { return }
        // 화면 언어 ↔ 배우는 언어를 국기로 (예: 🇰🇷 → 🇮🇩)
        let native = AppLanguage.native.flag
        let learning = AppLanguage.learning.flag
        switch direction {
        case .kor2ind:
            config.title = "\(native) → \(learning)"
            b.accessibilityLabel = String(localized: "뜻 보고 \(AppLanguage.learning.localizedName) 입력")
        case .ind2kor:
            config.title = "\(learning) → \(native)"
            b.accessibilityLabel = String(localized: "\(AppLanguage.learning.localizedName) 보고 뜻 입력")
        }
        config.baseBackgroundColor = Self.keyBackground
        config.baseForegroundColor = .label
        config.background.strokeColor = .separator
        config.background.strokeWidth = 0.5
        b.configuration = config
    }

    @objc private func didTapDirection() {
        direction = direction.toggled
        KeyboardSettings.inputDirection = direction
        styleDirectionButton(directionButton)
        collectionView.reloadData()
    }

    private func makeBarButton(systemName: String) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.image = UIImage(systemName: systemName,
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .medium))
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        config.baseBackgroundColor = Self.keyBackground
        config.baseForegroundColor = .label
        let b = UIButton(configuration: config)
        b.setContentHuggingPriority(.required, for: .horizontal)
        b.setContentCompressionResistancePriority(.required, for: .horizontal)
        return b
    }

    private func applyAppearance(dark: Bool) {
        // 어두운 키보드를 쓰는 입력창이면 시스템이 밝은 모드여도 어둡게 그린다
        view.overrideUserInterfaceStyle = dark ? .dark : .unspecified
        collectionView.reloadData()
    }

    // MARK: - Data

    private func loadPhrases() {
        let phrases = SharedPhraseReader.loadPhrases()
        let phraseItems: [Item] = phrases.map { .phrase($0) }
        let slangItems: [Item] = (KeyboardSettings.slangEnabled && SlangPair.isAvailable)
            ? SharedSlangReader.loadAll().map { .slang($0) }
            : []
        items = phraseItems + slangItems

        applyFilter()
    }

    private func applyFilter() {
        switch currentFilter {
        case .all:
            filtered = items
        case .positive:
            filtered = items.filter { $0.polarity == .positive }
        case .negative:
            filtered = items.filter { $0.polarity == .negative }
        case .slang:
            filtered = items.filter { $0.isSlang }
        }
        emptyLabel.isHidden = !filtered.isEmpty
        emptyLabel.text = items.isEmpty
            ? String(localized: "메인 앱에서 표현을 먼저 저장해주세요")
            : String(localized: "이 분류에 해당하는 항목이 없어요")
        collectionView.reloadData()
    }

    // MARK: - Actions

    @objc private func didTapFilter(_ sender: UIButton) {
        guard let filter = Filter(rawValue: sender.tag) else { return }
        currentFilter = filter
        applyFilter()
        // 모든 필터 버튼 스타일 갱신
        if let stack = sender.superview as? UIStackView {
            for case let b as UIButton in stack.arrangedSubviews {
                styleFilterButton(b, selected: b.tag == filter.rawValue)
            }
        }
    }

    @objc private func didTapBackspace() {
        textDocumentProxy.deleteBackward()
    }

    @objc private func didLongPressBackspace(_ gr: UILongPressGestureRecognizer) {
        switch gr.state {
        case .began:
            backspaceTimer?.invalidate()
            backspaceTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { [weak self] _ in
                self?.textDocumentProxy.deleteBackward()
            }
        case .ended, .cancelled, .failed:
            backspaceTimer?.invalidate()
            backspaceTimer = nil
        default:
            break
        }
    }
}

// MARK: - Table

extension KeyboardViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        filtered.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "chip", for: indexPath) as! ChipCell
        cell.configure(with: filtered[indexPath.item], direction: direction)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let item = filtered[indexPath.item]
        let textToInsert: String
        switch direction {
        case .kor2ind: textToInsert = item.indonesian
        case .ind2kor: textToInsert = item.korean
        }
        textDocumentProxy.insertText(textToInsert)
        // 짧은 시각 피드백 ('동작 줄이기'면 생략)
        if !UIAccessibility.isReduceMotionEnabled, let cell = collectionView.cellForItem(at: indexPath) {
            UIView.animate(withDuration: 0.12, animations: {
                cell.transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
            }) { _ in
                UIView.animate(withDuration: 0.12) {
                    cell.transform = .identity
                }
            }
        }
    }
}

// MARK: - Color palette by category

enum ChipPalette {
    /// 앱과 같은 색 규칙 (→ 앱의 Brand). 확장에는 색 에셋이 없어 값을 여기 적는다.
    /// 순서: 기본 / 고대비 / 다크 / 다크 고대비. 글자 대비 4.5:1, 고대비 7:1 이상.
    private static func dyn(_ light: UInt32, _ lightHC: UInt32, _ dark: UInt32, _ darkHC: UInt32) -> UIColor {
        func rgb(_ v: UInt32) -> UIColor {
            UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        }
        return UIColor { t in
            let hc = t.accessibilityContrast == .high
            return t.userInterfaceStyle == .dark ? rgb(hc ? darkHC : dark) : rgb(hc ? lightHC : light)
        }
    }

    /// 카테고리별 대표 색.
    static let slang     = dyn(0x62657A, 0x44475A, 0xA9ADC6, 0xCDD0E4)   // 보조 글자색
    static let positive  = dyn(0x1C7431, 0x145724, 0x5BD27A, 0x93E5A8)   // Good
    static let negative  = dyn(0x9A4B00, 0x6E3500, 0xFFA54D, 0xFFC084)   // 주황 글자
    static let neutral   = dyn(0x3B4CCA, 0x2B389F, 0xA8B4FF, 0xC6CEFF)   // 쪽빛

    static func colors(for item: KeyboardViewController.Item) -> (bg: UIColor, fg: UIColor, secondary: UIColor) {
        let base: UIColor
        if item.isSlang {
            base = slang
        } else {
            switch item.polarity {
            case .positive: base = positive
            case .negative: base = negative
            case .neutral: base = neutral
            }
        }
        // 뜻 글자도 같은 색으로 (흐리게 하면 대비가 4.5:1 아래로 떨어진다)
        return (base.withAlphaComponent(0.14), base, base)
    }

    static func filterColor(_ filter: KeyboardViewController.Filter) -> UIColor {
        switch filter {
        case .all:      return neutral
        case .positive: return positive
        case .negative: return negative
        case .slang:    return slang
        }
    }
}

// MARK: - Chip cell (그리드)

final class ChipCell: UICollectionViewCell {
    static let maxWidth: CGFloat = 280

    private let primaryLabel = UILabel()
    private let secondaryLabel = UILabel()
    private let backgroundFill = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)

        backgroundFill.translatesAutoresizingMaskIntoConstraints = false
        backgroundFill.layer.cornerRadius = 12
        backgroundFill.layer.borderWidth = 1
        backgroundFill.layer.masksToBounds = true
        contentView.addSubview(backgroundFill)

        primaryLabel.font = KeyboardViewController.scaledFont(17, weight: .semibold, style: .body)
        primaryLabel.adjustsFontForContentSizeCategory = true
        primaryLabel.numberOfLines = 1
        primaryLabel.lineBreakMode = .byTruncatingTail
        primaryLabel.translatesAutoresizingMaskIntoConstraints = false

        // 뜻 줄도 본문 크기다. 위 줄과는 굵기로 구분한다
        secondaryLabel.font = KeyboardViewController.scaledFont(17, weight: .regular, style: .body)
        secondaryLabel.adjustsFontForContentSizeCategory = true
        secondaryLabel.numberOfLines = 1
        secondaryLabel.lineBreakMode = .byTruncatingTail
        secondaryLabel.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView(arrangedSubviews: [primaryLabel, secondaryLabel])
        stack.axis = .vertical
        stack.spacing = 0
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            backgroundFill.topAnchor.constraint(equalTo: contentView.topAnchor),
            backgroundFill.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            backgroundFill.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            backgroundFill.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with item: KeyboardViewController.Item, direction: InputDirection) {
        let primary: String
        let secondary: String
        switch direction {
        case .kor2ind:
            primary = item.korean.isEmpty ? String(localized: "(뜻 없음)") : item.korean
            secondary = item.indonesian
        case .ind2kor:
            primary = item.indonesian
            secondary = item.korean.isEmpty ? String(localized: "(뜻 없음)") : item.korean

        }
        primaryLabel.text = primary
        // 분류(긍정·부정·슬랭)는 색으로 보이니, '색상 없이 구별'을 켜면 글자로도 붙인다
        let category = item.categoryName
        let showsCategory = UIAccessibility.shouldDifferentiateWithoutColor && category != nil
        secondaryLabel.text = [secondary, item.sub, showsCategory ? category : nil]
            .compactMap { $0 }.filter { !$0.isEmpty }
            .joined(separator: " · ")

        // VoiceOver 는 칩 하나를 버튼 하나로 읽는다: 뜻·문장, 분류
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = primary
        accessibilityValue = [secondary, item.sub, category].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")

        let palette = ChipPalette.colors(for: item)
        backgroundFill.backgroundColor = palette.bg
        backgroundFill.layer.borderColor = palette.fg.withAlphaComponent(0.35).cgColor
        primaryLabel.textColor = palette.fg
        secondaryLabel.textColor = palette.secondary
    }

    /// estimatedItemSize + automaticSize 와 함께 동작 — 폭 제한
    override func preferredLayoutAttributesFitting(_ layoutAttributes: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        let attr = super.preferredLayoutAttributesFitting(layoutAttributes)
        // 너무 길면 잘라내서 한 줄에 여러개 들어가게
        if attr.frame.width > Self.maxWidth {
            attr.frame.size.width = Self.maxWidth
        }
        return attr
    }
}
