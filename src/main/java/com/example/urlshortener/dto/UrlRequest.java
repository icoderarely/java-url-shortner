package com.example.urlshortener.dto;

import jakarta.validation.constraints.NotBlank;

public class UrlRequest {

    @NotBlank(message = "Original URL is required")
    private String originalUrl;

    private String customCode;

    public UrlRequest() {
    }

    public UrlRequest(String originalUrl) {
        this.originalUrl = originalUrl;
    }

    public UrlRequest(String originalUrl, String customCode) {
        this.originalUrl = originalUrl;
        this.customCode = customCode;
    }

    public String getOriginalUrl() {
        return originalUrl;
    }

    public void setOriginalUrl(String originalUrl) {
        this.originalUrl = originalUrl;
    }

    public String getCustomCode() {
        return customCode;
    }

    public void setCustomCode(String customCode) {
        this.customCode = customCode;
    }
}
