import Foundation
import simd

public struct ExpressionError: LocalizedError {
    public let message: String
    public var errorDescription: String? { message }
}

public struct ExpressionObjective: Objective2D {
    public let source: String
    private let root: Expression

    public init(_ source: String) throws {
        guard source.utf8.count <= 512, source.utf8.allSatisfy({ $0 < 128 }) else {
            throw ExpressionError(message: "Use up to 512 ASCII characters, including * for multiplication.")
        }
        var parser = Parser(input: Array(source))
        root = try parser.parse()
        self.source = source
    }

    public func sample(at point: SIMD2<Double>) -> ObjectiveSample {
        let result = root.evaluate(point)
        let h = result.second
        return ObjectiveSample(value: result.value, gradient: result.gradient,
                               hessian: simd_double2x2(columns: (SIMD2(h.x,h.y), SIMD2(h.y,h.z))))
    }
}

// Second-order forward differentiation. Store only xx, xy and yy by symmetry.
private struct Jet {
    let value: Double
    var gradient = SIMD2<Double>.zero
    var second = SIMD3<Double>.zero
    static let invalid = Jet(value: .nan, gradient: .init(repeating: .nan), second: .init(repeating: .nan))

    func map(_ output: Double, _ first: Double, _ curvature: Double) -> Jet {
        let outer = SIMD3(gradient.x*gradient.x, gradient.x*gradient.y, gradient.y*gradient.y)
        return Jet(value: output, gradient: first*gradient, second: first*second + curvature*outer)
    }

    func product(_ other: Jet) -> Jet {
        let a = gradient, b = other.gradient
        let cross = SIMD3(2*a.x*b.x, a.x*b.y + a.y*b.x, 2*a.y*b.y)
        return Jet(value: value*other.value, gradient: value*b + other.value*a,
                   second: value*other.second + other.value*second + cross)
    }
}

private enum Function: String { case sin, cos, exp, log, sqrt }

private indirect enum Expression: Sendable {
    case number(Double), variable(Int), call(Function, Expression)
    case binary(Character, Expression, Expression)
    case power(Expression, Double)

    func evaluate(_ point: SIMD2<Double>) -> Jet {
        let result = compute(point)
        return result.value.isFinite ? result : .invalid
    }

    private func compute(_ point: SIMD2<Double>) -> Jet {
        switch self {
        case .number(let n): return Jet(value: n)
        case .variable(let axis):
            return Jet(value: point[axis], gradient: axis == 0 ? SIMD2(1,0) : SIMD2(0,1))
        case .call(let function, let argument):
            let a = argument.evaluate(point), x = a.value
            switch function {
            case .sin: return a.map(sin(x), cos(x), -sin(x))
            case .cos: return a.map(cos(x), -sin(x), -cos(x))
            case .exp:
                let e = exp(x)
                return a.map(e, e, e)
            case .log: return x > 0 ? a.map(log(x), 1/x, -1/x/x) : .invalid
            case .sqrt:
                guard x >= 0 else { return .invalid }
                let s = sqrt(x)
                return a.map(s, 0.5/s, -0.25/s/x)
            }
        case .power(let base, let n):
            let a = base.evaluate(point), x = a.value
            guard x.isFinite, x != 0 || n > 0, x >= 0 || n == n.rounded() else { return .invalid }
            // The real fractional-power domain ends at zero. Retain the
            // boundary value for plotting but require two-sided derivatives.
            if x == 0 && n != n.rounded() {
                return Jet(value: 0, gradient: .init(repeating: .nan), second: .init(repeating: .nan))
            }
            if n == 1 { return a }
            if n == 0 { return a.map(1, 0, 0) }
            return a.map(pow(x,n), n*pow(x,n-1), n*(n-1)*pow(x,n-2))
        case .binary(let op, let lhs, let rhs):
            let a = lhs.evaluate(point), b = rhs.evaluate(point)
            switch op {
            case "+": return Jet(value: a.value+b.value, gradient: a.gradient+b.gradient, second: a.second+b.second)
            case "-": return Jet(value: a.value-b.value, gradient: a.gradient-b.gradient, second: a.second-b.second)
            case "*": return a.product(b)
            default:
                guard b.value != 0 else { return .invalid }
                let inverse = 1/b.value
                return a.product(b.map(inverse, -inverse*inverse, 2*inverse*inverse*inverse))
            }
        }
    }

    var depth: Int {
        switch self {
        case .number, .variable: 1
        case .call(_, let a), .power(let a, _): 1 + a.depth
        case .binary(_, let a, let b): 1 + max(a.depth,b.depth)
        }
    }

    var isConstant: Bool {
        switch self {
        case .number: true
        case .variable: false
        case .call(_, let a), .power(let a, _): a.isConstant
        case .binary(_, let a, let b): a.isConstant && b.isConstant
        }
    }
}

private struct Parser {
    let input: [Character]
    var index = 0

    mutating func parse() throws -> Expression {
        let root = try expression(0, depth: 0)
        skipSpaces()
        guard index == input.count else { throw error("Unexpected input. Use * between factors.") }
        guard root.depth <= 32 else { throw error("Simplify the expression to 32 levels or fewer.") }
        return root
    }

    func error(_ message: String) -> ExpressionError {
        ExpressionError(message: "Position \(index+1). \(message)")
    }

    var current: Character? { index < input.count ? input[index] : nil }

    mutating func skipSpaces() {
        while current?.isWhitespace == true { index += 1 }
    }

    // Prefix signs bind less tightly than ^. Equal binding powers on the
    // right of ^ give right association and allow signed exponents.
    mutating func expression(_ minimum: Int, depth: Int) throws -> Expression {
        guard depth < 32 else { throw error("Too deeply nested. Limit nesting to 32 levels.") }
        skipSpaces()
        var lhs: Expression
        if let sign = current, sign == "+" || sign == "-" {
            index += 1
            let operand = try expression(3, depth: depth+1)
            lhs = sign == "-" ? .binary("*", .number(-1), operand) : operand
        } else {
            lhs = try atom(depth)
        }
        while true {
            skipSpaces()
            guard let op = current, "+-*/^".contains(op) else { break }
            let precedence = op == "^" ? 4 : ("*/".contains(op) ? 2 : 1)
            if precedence < minimum { break }
            index += 1
            let rhs = try expression(op == "^" ? precedence : precedence+1, depth: depth+1)
            if op != "^" {
                lhs = .binary(op, lhs, rhs)
            } else if rhs.isConstant {
                let n = rhs.evaluate(.zero).value
                guard n.isFinite else { throw error("The exponent must be finite.") }
                lhs = .power(lhs, n)
            } else {
                lhs = .call(.exp, .binary("*", rhs, .call(.log, lhs)))
            }
        }
        return lhs
    }

    mutating func atom(_ depth: Int) throws -> Expression {
        let start = index
        if current?.isNumber == true || current == "." {
            while current?.isNumber == true { index += 1 }
            if current == "." {
                index += 1
                while current?.isNumber == true { index += 1 }
            }
            if current == "e" || current == "E" {
                index += 1
                if current == "+" || current == "-" { index += 1 }
                while current?.isNumber == true { index += 1 }
            }
            guard let n = Double(String(input[start..<index])), n.isFinite else {
                throw error("Expected a finite decimal such as 0.5 or 1e-3.")
            }
            return .number(n)
        }
        while current?.isLetter == true { index += 1 }
        let name = String(input[start..<index])
        switch name {
        case "x": return .variable(0)
        case "y": return .variable(1)
        case "pi": return .number(.pi)
        case "e": return .number(exp(1))
        default: break
        }
        let function = Function(rawValue: name)
        guard name.isEmpty || function != nil else {
            throw error("Unknown name '\(name)'. Use x, y, pi, e, sin, cos, exp, log or sqrt.")
        }
        skipSpaces()
        guard current == "(" else { throw error("Expected a number, variable or parenthesized expression.") }
        index += 1
        let inner = try expression(0, depth: depth+1)
        skipSpaces()
        guard current == ")" else { throw error("Expected ')'.") }
        index += 1
        guard let function else { return inner }
        let call = Expression.call(function, inner)
        // Constant calls such as sqrt(0) have zero spatial derivatives.
        if inner.isConstant {
            let value = call.evaluate(.zero).value
            if value.isFinite { return .number(value) }
        }
        return call
    }
}

extension ExpressionObjective {
    public func isDefined(from lower: SIMD2<Double>, to upper: SIMD2<Double>) -> Bool {
        root.bounds(lower, upper) != nil
    }
}

// Conservative cell bounds catch poles even between finite grid vertices.
// Correlated terms may overestimate a range and leave a small blank margin.
private extension Expression {
    func bounds(_ low: SIMD2<Double>, _ high: SIMD2<Double>) -> ClosedRange<Double>? {
        func range(_ values: Double...) -> ClosedRange<Double>? {
            guard values.allSatisfy(\.isFinite), let min = values.min(), let max = values.max() else { return nil }
            return min...max
        }
        switch self {
        case .number(let n): return n...n
        case .variable(let i): return low[i]...high[i]
        case .call(let function, let argument):
            guard let interval = argument.bounds(low, high) else { return nil }
            let a = interval.lowerBound, b = interval.upperBound
            switch function {
            case .sin, .cos:
                // Both derivatives have magnitude at most one.
                let center = a/2+b/2, radius = b/2-a/2
                let value = function == .sin ? sin(center) : cos(center)
                return range(max(-1,value-radius), min(1,value+radius))
            case .log: return a > 0 ? range(log(a),log(b)) : nil
            case .sqrt: return a >= 0 ? range(sqrt(a),sqrt(b)) : nil
            case .exp: return range(exp(a),exp(b))
            }
        case .power(let base, let n):
            guard let interval = base.bounds(low, high) else { return nil }
            let a = interval.lowerBound, b = interval.upperBound
            if a < 0 && n != n.rounded() { return nil }
            if interval.contains(0) {
                guard n > 0 else { return nil }
                return range(pow(a,n),0,pow(b,n))
            }
            return range(pow(a,n),pow(b,n))
        case .binary(let op, let lhs, let rhs):
            guard let left = lhs.bounds(low, high), let right = rhs.bounds(low, high) else { return nil }
            let a = left.lowerBound, b = left.upperBound, c = right.lowerBound, d = right.upperBound
            switch op {
            case "+": return range(a+c,b+d)
            case "-": return range(a-d,b-c)
            case "*": return range(a*c,a*d,b*c,b*d)
            default: return right.contains(0) ? nil : range(a/c,a/d,b/c,b/d)
            }
        }
    }
}
