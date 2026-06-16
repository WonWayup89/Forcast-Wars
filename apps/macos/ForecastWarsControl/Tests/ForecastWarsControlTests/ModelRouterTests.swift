import Testing
@testable import ForecastWarsControl

struct ModelRouterTests {
    @Test func privacyModeRoutesToLocalModel() {
        let router = ModelRouter(useLocalModels: true, useCloudFallback: false)
        let selection = router.select(
            request: ModelRouteRequest(
                taskClass: .debateOpening,
                input: "Private prompt",
                requiresHighReasoning: true,
                privacyMode: true
            )
        )
        
        #expect(selection.layer == .localOllama)
        #expect(selection.provider == .localFree)
        #expect(selection.estimatedCostUsd == 0)
    }
    
    @Test func highReasoningRoutesToCloudWhenAllowed() {
        let router = ModelRouter(useLocalModels: true, useCloudFallback: true)
        let selection = router.select(
            request: ModelRouteRequest(
                taskClass: .debateJudge,
                input: "Judge this debate",
                requiresHighReasoning: true
            )
        )
        
        #expect(selection.layer == .cloudOpenAI)
        #expect(selection.provider == .paidCloud)
    }
    
    @Test func factCheckPromptIncludesClaims() {
        let prompt = DebatePrompts.factCheckPrompt(claims: ["Claim one", "Claim two"])
        
        #expect(prompt.contains("Claim one"))
        #expect(prompt.contains("Claim two"))
        #expect(prompt.contains("VERDICT"))
    }
}
