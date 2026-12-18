# Puts families of rules in the main context behind one regex each, because VS Code tokenizes faster the fewer regexes a context has.
#
# vscode-oniguruma searches a line under 1000 bytes with an Oniguruma RegSet, which looks ahead from the current position for each regex
# of the context, up to the end of the line where nothing fits, at every step of the tokenizer, also when another regex matches right
# there. So every regex in the main context costs time at every step, also in every bracket and block, which include the main context.
#
# A gate is a range that starts, without taking any text, where one of its rules matches, holds these rules, and ends again right after
# the one that matched. Its start is a lookahead for the first characters the rules can start with, so that Oniguruma can skip to them,
# followed by a lookahead for any of the rules. The rules then match exactly where and in the order they did without the gate, as long
# as the first characters are right, and the gate's range adds no scope. A family of match rules becomes one match rule instead.

# a placeholder for the gate's start, replaced by GateFamilies once the rules have their final regexes
GATE_PLACEHOLDER = "(?=GATE)"

# Returns a gate for the rules with the given names. first is a character class with every character these rules can start with,
# counting what their lookaheads check first.
def gate(first, *names)
    {
        begin: "(?=#{first})#{GATE_PLACEHOLDER}",
        # "\G" is the position where the gate started, so this ends the gate wherever its rule has taken it
        end: "(?!\\G)",
        patterns: names.map { |name| { include: "##{name}" } },
    }
end

class GateFamilies < GrammarTransform
    def post_transform(grammar_hash)
        repository = grammar_hash[:repository]
        grammar_hash[:patterns].map! do |rule|
            next rule unless field(rule, :begin)&.end_with?(GATE_PLACEHOLDER)
            first = field(rule, :begin).delete_suffix(GATE_PLACEHOLDER)
            members = field(rule, :patterns).flat_map { |included| members(repository, included) }
            if members.all? { |member| field(member, :match) }
                merge(first, members)
            else
                rule.merge(begin: first + "(?=#{alternation(members.map { |member| [field(member, :begin) || field(member, :match), 0] })[0]})")
            end
        end
        grammar_hash
    end

    private

    def field(rule, key)
        rule[key] || rule[key.to_s]
    end

    # the rules with a regex that vscode-textmate searches for a rule, in its order
    def members(repository, rule)
        if (included = field(rule, :include))
            raise "a gate can't hold #{included}" unless included.start_with?("#")
            name = included.delete_prefix("#")
            return members(repository, repository[name.to_sym] || repository[name])
        end
        return [rule] if field(rule, :match) || field(rule, :begin)
        raise "a gate can't hold the name of #{rule}" if field(rule, :name) || field(rule, :contentName)
        (field(rule, :patterns) || []).flat_map { |inner| members(repository, inner) }
    end

    # Returns the regexes as one alternation, and the number of the first capture group of each, given with the number of groups to
    # put around it.
    def alternation(regexes_and_wrappers)
        group_count = 0
        alternatives = []
        firsts = regexes_and_wrappers.map do |regex, wrappers|
            shifted, groups = shift_backreferences(regex, group_count + wrappers)
            alternatives << "(?:#{"(" * wrappers}#{shifted}#{")" * wrappers})"
            first_group = group_count + 1
            group_count += wrappers + groups
            first_group
        end
        [alternatives.join("|"), firsts]
    end

    # Returns one rule that matches what the given match rules do, with the same scopes, because without a range around them, the
    # tokenizer needs no further steps to enter and leave it. Puts a group around each regex for the name of its rule, and another one
    # for its capture 0.
    def merge(first, rules)
        rules.each do |rule|
            names = [field(rule, :name), *(field(rule, :captures) || {}).values.map { |capture| field(capture, :name) }]
            raise "a gate can't merge names with backreferences, like in #{rule}" if names.compact.any? { |name| name.include?("$") }
        end
        wrapped = rules.map { |rule| [rule, [field(rule, :name) && { name: field(rule, :name) }, field(rule, :captures)&.then { |c| c["0"] || c[:"0"] }].compact] }
        regexes, firsts = alternation(wrapped.map { |rule, wrappers| [field(rule, :match), wrappers.length] })
        captures = {}
        wrapped.zip(firsts).each do |(rule, wrappers), first_group|
            wrappers.each_with_index { |wrapper, index| captures[(first_group + index).to_s] = wrapper }
            (field(rule, :captures) || {}).each do |number, capture|
                captures[(first_group + wrappers.length + number.to_s.to_i - 1).to_s] = capture unless number.to_s == "0"
            end
        end
        { match: "#{first}(?:#{regexes})", captures: captures }
    end

    # Returns the regex with its numbered backreferences shifted by the given number, so that it can follow other regexes in an
    # alternation, and the number of its capture groups.
    # Refuses "\G", because it means the start of the gate inside of it, and named groups and backreferences, whose names could clash
    # with those of the other rules.
    def shift_backreferences(regex, offset)
        result = +""
        groups = 0
        in_class = 0
        position = 0
        while position < regex.length
            char = regex[position]
            if char == "\\"
                escaped = regex[position + 1]
                if in_class == 0 && escaped =~ /[1-9]/
                    digits = regex[position + 1..][/\A\d+/]
                    result << "\\k<#{digits.to_i + offset}>"
                    position += 1 + digits.length
                    next
                end
                raise "a gate can't hold #{regex}" if in_class == 0 && escaped =~ /[Gkg]/
                result << regex[position, 2]
                position += 2
                next
            end
            if char == "["
                in_class += 1
                # a "]" right at the start of a class, or behind its "^", is a character of it
                start = regex[position + 1..][/\A\^?\]?/]
                result << char << start
                position += 1 + start.length
                next
            end
            in_class -= 1 if char == "]" && in_class > 0
            if char == "(" && in_class == 0
                if regex[position + 1] != "?"
                    groups += 1
                elsif regex[position + 2] == "'" || regex[position + 2] == "P" || (regex[position + 2] == "<" && regex[position + 3] !~ /[=!]/)
                    raise "a gate can't hold #{regex}"
                end
            end
            result << char
            position += 1
        end
        raise "unbalanced brackets in #{regex}" unless in_class == 0
        [result, groups]
    end
end

# runs after the builder's own transforms, which give the rules their final regexes
Grammar.register_transform(GateFamilies.new, 250)
