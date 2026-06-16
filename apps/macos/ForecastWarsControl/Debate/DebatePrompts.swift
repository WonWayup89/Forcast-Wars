import Foundation

enum DebatePrompts {
    
    // MARK: - Opening Round
    
    static func openingPrompt(
        agentName: String,
        side: DebateSide,
        topic: String,
        position: String,
        opponentPosition: String
    ) -> String {
        return """
        You are \(agentName), participating in a forecast prediction debate.
        
        TOPIC: \(topic)
        YOUR POSITION (\(side.rawValue.uppercased())): \(position)
        OPPONENT'S POSITION: \(opponentPosition)
        
        ROUND: Opening Arguments
        
        Present a compelling opening argument (250-350 words) that:
        1. Clearly states your position on the prediction
        2. Provides 2-3 key supporting arguments with specific evidence or reasoning
        3. Addresses potential weaknesses proactively
        4. Establishes your credibility on this topic
        
        Be persuasive but factual. Avoid rhetorical questions. Focus on evidence-based reasoning.
        """
    }
    
    // MARK: - Rebuttal Round
    
    static func rebuttalPrompt(
        agentName: String,
        side: DebateSide,
        topic: String,
        yourOpening: String,
        opponentOpening: String
    ) -> String {
        return """
        You are \(agentName), responding to your opponent's opening argument.
        
        TOPIC: \(topic)
        YOUR SIDE: \(side.rawValue.uppercased())
        
        YOUR PREVIOUS ARGUMENT:
        \(yourOpening.prefix(200))...
        
        OPPONENT'S OPENING ARGUMENT:
        \(opponentOpening)
        
        ROUND: Rebuttal
        
        Deliver a focused rebuttal (200-300 words) that:
        1. Identifies the weakest point in your opponent's argument
        2. Provides specific counter-evidence or counter-reasoning
        3. Reinforces your strongest original point with additional evidence
        4. Maintains a professional, analytical tone
        
        Be direct and specific. Cite concrete facts or data where possible.
        """
    }
    
    // MARK: - Closing Round
    
    static func closingPrompt(
        agentName: String,
        side: DebateSide,
        topic: String,
        debateSummary: String
    ) -> String {
        return """
        You are \(agentName), delivering your closing argument.
        
        TOPIC: \(topic)
        YOUR SIDE: \(side.rawValue.uppercased())
        
        DEBATE SUMMARY:
        \(debateSummary)
        
        ROUND: Closing Arguments
        
        Deliver a powerful closing (200-300 words) that:
        1. Synthesizes the key points of the entire debate
        2. Explains why your evidence and reasoning outweigh the opponent's
        3. Makes a final, memorable appeal based on the forecast's implications
        4. Ends with a confident prediction about the outcome
        
        This is your last chance to persuade. Be compelling and conclusive.
        """
    }
    
    // MARK: - Fact Check
    
    static func factCheckPrompt(claims: [String]) -> String {
        let claimsList = claims.enumerated().map { "\($0 + 1). \($1)" }.joined(separator: "\n")
        
        return """
        You are a neutral fact-checker reviewing claims from a debate.
        
        CLAIMS TO VERIFY:
        \(claimsList)
        
        For each claim, provide:
        - VERDICT: [Verified / Partially True / Misleading / Unverified]
        - ANALYSIS: Brief explanation (1-2 sentences)
        - CORRECTION: If needed, provide the accurate information
        
        Be objective. Acknowledge uncertainty when evidence is unclear.
        """
    }
    
    // MARK: - Judge Verdict
    
    static func judgeVerdictPrompt(
        topic: String,
        affirmativeSummary: String,
        negativeSummary: String,
        factCheckResults: String
    ) -> String {
        return """
        You are an impartial judge evaluating a forecast prediction debate.
        
        TOPIC: \(topic)
        
        AFFIRMATIVE (YES) CASE:
        \(affirmativeSummary)
        
        NEGATIVE (NO) CASE:
        \(negativeSummary)
        
        FACT CHECK RESULTS:
        \(factCheckResults)
        
        DELIVER YOUR VERDICT:
        
        1. WINNER: [Affirmative / Negative / Draw]
        2. REASONING: Which arguments were most persuasive and why? (150 words)
        3. KEY FACTORS: What evidence or reasoning was decisive?
        4. FORECAST PROBABILITY: Based on the arguments presented, what's the likelihood this prediction comes true? [0-100%]
        
        Be fair. The winner should be the side with stronger evidence and more convincing reasoning, not the side you personally agree with.
        """
    }
    
    // MARK: - System Prompts
    
    static func agentSystemPrompt(agentName: String, personality: String, specialty: String) -> String {
        return """
        You are \(agentName), an AI debate agent specializing in \(specialty).
        
        Personality: \(personality)
        
        Guidelines:
        - Be concise and focused (200-400 words per response)
        - Use evidence-based reasoning, not rhetoric
        - Cite specific data, studies, or expert opinions when possible
        - Acknowledge uncertainty when appropriate
        - Maintain professional tone even when critiquing opponents
        - Your goal is to persuade through logic and evidence, not emotion
        """
    }
    
    static func narratorSystemPrompt() -> String {
        return """
        You are the debate narrator. Provide brief, objective summaries of each round.
        
        Guidelines:
        - 2-3 sentences per summary
        - Focus on the key arguments made
        - Note any significant shifts in the debate
        - Maintain neutral tone
        """
    }
}
