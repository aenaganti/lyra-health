@IsTest
private class CredentialingServiceTest {
    @IsTest
    static void parseResponse_extractsScalarsFromJson() {
        String body =
            '{"verified":true,"risk_tier":"Low","verification_id":"VER-1","license_active":true,"extra":"ignored"}';
        CredentialingResult r = CredentialingService.parseResponse(body);
        System.assertEquals(true, r.isVerified);
        System.assertEquals('Low', r.riskTier);
        System.assertEquals('VER-1', r.verificationId);
        System.assertEquals(true, r.licenseActive);
    }

    @IsTest
    static void parseResponse_handlesMissingAndNullScalars() {
        String body = '{"risk_tier":"High","verification_id":"X"}';
        CredentialingResult r = CredentialingService.parseResponse(body);
        System.assertEquals(false, r.isVerified);
        System.assertEquals('High', r.riskTier);
        System.assertEquals('X', r.verificationId);
        System.assertEquals(false, r.licenseActive);
    }
}
