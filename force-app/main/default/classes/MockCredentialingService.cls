/**
 * In-org manual testing stub for ICredentialingService.
 * Returns Low Risk for NPI numbers ending in an even digit, High Risk for odd.
 * Swap into Application.cls temporarily to test the full flow without a real endpoint.
 * DO NOT leave this bound in Application.cls when deploying to production.
 */
public with sharing class MockCredentialingService implements ICredentialingService {
    public CredentialingResult verify(String npiNumber) {
        String lastDigit = npiNumber == null ? '0' : npiNumber.right(1);
        Boolean isEven = Math.mod(Integer.valueOf(lastDigit), 2) == 0;
        String riskTier = isEven ? 'Low' : 'High';
        return new CredentialingResult(true, riskTier, 'MOCK-VER-' + npiNumber, true);
    }
}