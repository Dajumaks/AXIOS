
public struct Levenshtein {

    public init() {}

    public func distance(
        between first: String,
        and second: String
    ) -> Int {

        let source = Array(first)
        let target = Array(second)

        let rows = source.count + 1
        let columns = target.count + 1

        var matrix = Array(
            repeating: Array(repeating: 0, count: columns),
            count: rows
        )

        for row in 0..<rows {
            matrix[row][0] = row
        }

        for column in 0..<columns {
            matrix[0][column] = column
        }

        for row in 1..<rows {
            for column in 1..<columns {

                let cost = source[row - 1] == target[column - 1]
                    ? 0 : 1

                let deletion = matrix[row - 1][column] + 1
                let insertion = matrix[row][column - 1] + 1
                let substitution = matrix[row - 1][column - 1] + cost

                matrix[row][column] = min(
                    deletion,
                    insertion,
                    substitution
                )
            }
        }

        return matrix[rows - 1][columns - 1]
    }
}
