import SnapKit
import UIKit

final class HoundTableView: UITableView, HoundUIProtocol, HoundDynamicBorder, HoundDynamicCorners {
    // MARK: - HoundUIProtocol

    var properties: JSONRequestBody = [:]

    // MARK: - Properties

    var shouldAutomaticallyAdjustHeight: Bool = false {
        didSet {
            if shouldAutomaticallyAdjustHeight {
                invalidateIntrinsicContentSize()
                layoutIfNeeded()
            }
        }
    }

    /// Optional view to display when table is empty. If nil, falls back to a message label.
    private var emptyStateView: UIView?
    var emptyStateEnabled: Bool = false
    /// Message string to show if table is empty and no custom view is set.
    var emptyStateMessage: String = "No content available..."
    var emptyStateMessageColor: UIColor = .label
    /// Minimum height for the empty state (when using automatic height adjustment).
    var minimumEmptyStateHeight: CGFloat = 60.0

    var shouldMaskRoundedCorners: Bool { true }
    var staticCornerRadius: CGFloat? = Constant.Visual.Layer.defaultCornerRadius {
        didSet {
            guard oldValue != staticCornerRadius else { return }
            updateCornerRounding()
        }
    }
    var roundedCorners: HoundCornerRounding? {
        didSet {
            guard oldValue != roundedCorners else { return }
            updateCornerRounding()
        }
    }

    var borderWidth: Double {
        get { Double(layer.borderWidth) }
        set { layer.borderWidth = CGFloat(newValue) }
    }

    var borderColor: UIColor? {
        didSet {
            layer.borderColor = borderColor?.cgColor
        }
    }

    var shadowColor: UIColor? {
        didSet {
            if let shadowColor {
                layer.shadowColor = shadowColor.cgColor
            }
        }
    }

    var shadowOffset: CGSize? {
        didSet {
            if let shadowOffset {
                layer.shadowOffset = shadowOffset
            }
        }
    }

    var shadowRadius: CGFloat? {
        didSet {
            if let shadowRadius {
                layer.shadowRadius = shadowRadius
            }
        }
    }

    var shadowOpacity: Float? {
        didSet {
            if let shadowOpacity {
                layer.shadowOpacity = shadowOpacity
            }
        }
    }

    // MARK: - Override Properties

    override var intrinsicContentSize: CGSize {
        if shouldAutomaticallyAdjustHeight {
            layoutIfNeeded()
            let totalRows = numberOfRowsInAllSections()
            if totalRows == 0 && emptyStateEnabled {
                // If empty, ensure there's at least enough space for the empty state
                return CGSize(width: UIView.noIntrinsicMetric, height: minimumEmptyStateHeight)
            }
            else {
                return CGSize(width: UIView.noIntrinsicMetric, height: contentSize.height)
            }
        }
        else {
            return super.intrinsicContentSize
        }
    }

    override var contentSize: CGSize {
        didSet {
            if shouldAutomaticallyAdjustHeight {
                invalidateIntrinsicContentSize()
            }
        }
    }

    override var bounds: CGRect {
        didSet {
            updateCornerRounding()
        }
    }

    override var isUserInteractionEnabled: Bool {
        didSet {
            alpha = isUserInteractionEnabled ? 1 : 0.5
        }
    }

    // MARK: - Main

    init(style: UITableView.Style, huggingPriority: Float = UILayoutPriority.defaultLow.rawValue, compressionResistancePriority: Float = UILayoutPriority.defaultLow.rawValue) {
        super.init(frame: .zero, style: style)
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .horizontal)
        setContentHuggingPriority(UILayoutPriority(huggingPriority), for: .vertical)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .horizontal)
        setContentCompressionResistancePriority(UILayoutPriority(compressionResistancePriority), for: .vertical)
        applyDefaultSetup()
    }

    init() {
        super.init(frame: .zero, style: .plain)
        let priority = UILayoutPriority.defaultLow.rawValue
        setContentHuggingPriority(UILayoutPriority(priority), for: .horizontal)
        setContentHuggingPriority(UILayoutPriority(priority), for: .vertical)
        setContentCompressionResistancePriority(UILayoutPriority(priority), for: .horizontal)
        setContentCompressionResistancePriority(UILayoutPriority(priority), for: .vertical)
        applyDefaultSetup()
    }

    override init(frame: CGRect, style: UITableView.Style) {
        super.init(frame: frame, style: style)
        applyDefaultSetup()
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        checkForOversizedFrame()
        updateEmptyStateIfNeeded()
    }

    // MARK: - Override Functions

    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        updateCornerRounding()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateCornerRounding()
    }

    private func applyDefaultSetup() {
        contentMode = .scaleToFill
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        separatorStyle = .none
        translatesAutoresizingMaskIntoConstraints = false
        sectionHeaderTopPadding = 0
        backgroundColor = .systemBackground

        HoundSizeDebugView.install(on: self)
        updateCornerRounding()
        updateEmptyStateIfNeeded()
    }

    override func reloadData() {
        super.reloadData()
        if shouldAutomaticallyAdjustHeight {
            invalidateIntrinsicContentSize()
        }
        updateEmptyStateIfNeeded()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateDynamicBorderColor(using: previousTraitCollection)

        // UI has changed its appearance to dark/light mode
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            if let shadowColor {
                layer.shadowColor = shadowColor.cgColor
            }
        }
    }

    // MARK: - Empty State Handling

    /// Sets a custom view for the empty state (removes previous).
    func setEmptyStateView(_ view: UIView) {
        emptyStateView?.removeFromSuperview()
        emptyStateView = view
        updateEmptyStateIfNeeded()
    }

    /// Helper: Counts all rows in all sections.
    private func numberOfRowsInAllSections() -> Int {
        let dataSource = self.dataSource
        let sections = dataSource?.numberOfSections?(in: self) ?? 1
        var totalRows = 0
        for section in 0 ..< sections {
            totalRows += dataSource?.tableView(self, numberOfRowsInSection: section) ?? 0
        }
        return totalRows
    }

    /// Call this after data changes to update the empty state view.
    private func updateEmptyStateIfNeeded() {
        let totalRows = numberOfRowsInAllSections()
        guard emptyStateEnabled, totalRows == 0 else {
            emptyStateView?.removeFromSuperview()
            return
        }

        if emptyStateView == nil {
            let label = HoundLabel()
            // this label will get resized like crazy when the table view is resized, but we dont really care so disable the message
            label.debugCheckForOversizedFrame = false
            label.textAlignment = .center
            label.numberOfLines = 0
            label.lineBreakMode = .byWordWrapping
            label.adjustsFontSizeToFitWidth = false
            label.text = emptyStateMessage
            label.textColor = emptyStateMessageColor

            setEmptyStateView(label)
        }
        if let emptyView = emptyStateView, emptyView.superview !== self {
            addSubview(emptyView)
            emptyView.snp.makeConstraints { make in
                make.center.equalToSuperview()
            }
        }
    }
}
