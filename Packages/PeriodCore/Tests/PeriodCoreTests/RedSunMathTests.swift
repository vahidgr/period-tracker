import Testing
@testable import PeriodCore

@Suite struct RedSunMathTests {
    @Test func clampedStaysWithinTheUnitInterval() {
        #expect(RedSunMath.clamped01(-3) == 0)
        #expect(RedSunMath.clamped01(0.25) == 0.25)
        #expect(RedSunMath.clamped01(7) == 1)
        #expect(RedSunMath.clamped01(.nan) == 0)
        #expect(RedSunMath.clamped01(.infinity) == 1)
    }

    @Test func smoothstepEasesBetweenZeroAndOne() {
        #expect(RedSunMath.smoothstep(0) == 0)
        #expect(RedSunMath.smoothstep(1) == 1)
        #expect(abs(RedSunMath.smoothstep(0.5) - 0.5) < 1e-12)
        #expect(RedSunMath.smoothstep(0.25) < 0.25)
        #expect(RedSunMath.smoothstep(-2) == 0)
    }

    @Test func wrappedStaysBelowTheModulus() {
        #expect(RedSunMath.wrapped(13, modulus: 10) == 3)
        #expect(RedSunMath.wrapped(-3, modulus: 10) == 7)
        let tiny = RedSunMath.wrapped(-1e-18, modulus: 10)
        #expect(tiny >= 0 && tiny < 10)
    }

    @Test func wrappedIsSafeForInvalidModulusAndValue() {
        #expect(RedSunMath.wrapped(5, modulus: 0) == 0)
        #expect(RedSunMath.wrapped(5, modulus: -4) == 0)
        #expect(RedSunMath.wrapped(.nan, modulus: 4) == 0)
    }
}
