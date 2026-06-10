package com.example.urlshortener.service;

import com.example.urlshortener.dto.UrlRequest;
import com.example.urlshortener.dto.UrlResponse;
import com.example.urlshortener.entity.ShortUrl;
import com.example.urlshortener.entity.User;
import com.example.urlshortener.exception.AlreadyExistsException;
import com.example.urlshortener.exception.InvalidUrlException;
import com.example.urlshortener.exception.ResourceNotFoundException;
import com.example.urlshortener.exception.UnauthorizedException;
import com.example.urlshortener.repository.UrlRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.net.URI;
import java.security.SecureRandom;
import java.util.List;
import java.util.stream.Collectors;

@Service
public class UrlService {

    private static final String CHARACTERS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
    private static final int CODE_LENGTH = 8;
    private final SecureRandom random = new SecureRandom();

    private final UrlRepository urlRepository;

    public UrlService(UrlRepository urlRepository) {
        this.urlRepository = urlRepository;
    }

    @Transactional
    public UrlResponse createShortUrl(UrlRequest request, User user) {
        String originalUrl = request.getOriginalUrl().trim();
        validateUrl(originalUrl);

        String shortCode;
        if (request.getCustomCode() != null && !request.getCustomCode().trim().isEmpty()) {
            shortCode = request.getCustomCode().trim();
            validateCustomCode(shortCode);
            if (urlRepository.existsByShortCode(shortCode)) {
                throw new AlreadyExistsException("Custom code is already in use: " + shortCode);
            }
        } else {
            shortCode = generateUniqueShortCode();
        }

        ShortUrl shortUrl = new ShortUrl(originalUrl, shortCode, user);
        ShortUrl saved = urlRepository.save(shortUrl);
        return convertToResponse(saved);
    }

    @Transactional(readOnly = true)
    public Page<UrlResponse> getUserUrls(User user, String search, Pageable pageable) {
        Page<ShortUrl> urls;
        if (search != null && !search.trim().isEmpty()) {
            urls = urlRepository.findByUserAndShortCodeContainingIgnoreCase(user, search.trim(), pageable);
        } else {
            urls = urlRepository.findByUser(user, pageable);
        }
        return urls.map(this::convertToResponse);
    }

    @Transactional(readOnly = true)
    public UrlResponse getUrlDetails(Long id, User user) {
        ShortUrl shortUrl = urlRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Short URL not found with id: " + id));

        if (!shortUrl.getUser().getId().equals(user.getId())) {
            throw new UnauthorizedException("You do not have permission to access this URL resource");
        }

        return convertToResponse(shortUrl);
    }

    @Transactional
    public void deleteUrl(Long id, User user) {
        ShortUrl shortUrl = urlRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Short URL not found with id: " + id));

        if (!shortUrl.getUser().getId().equals(user.getId())) {
            throw new UnauthorizedException("You do not have permission to delete this URL resource");
        }

        urlRepository.delete(shortUrl);
    }

    @Transactional
    public String getOriginalUrlAndIncrementClick(String shortCode) {
        ShortUrl shortUrl = urlRepository.findByShortCode(shortCode)
                .orElseThrow(() -> new ResourceNotFoundException("Short URL not found with code: " + shortCode));

        shortUrl.setClickCount(shortUrl.getClickCount() + 1);
        urlRepository.save(shortUrl);
        return shortUrl.getOriginalUrl();
    }

    @Transactional(readOnly = true)
    public List<UrlResponse> getTop5Urls(User user) {
        List<ShortUrl> urls = urlRepository.findTop5ByUserOrderByClickCountDesc(user);
        return urls.stream()
                .map(this::convertToResponse)
                .collect(Collectors.toList());
    }

    // Helper Methods
    private void validateUrl(String url) {
        if (url == null || url.isEmpty()) {
            throw new InvalidUrlException("Original URL cannot be empty");
        }
        if (!url.startsWith("http://") && !url.startsWith("https://")) {
            throw new InvalidUrlException("URL must start with http:// or https://");
        }
        try {
            URI.create(url).toURL();
        } catch (Exception e) {
            throw new InvalidUrlException("Invalid URL format: " + e.getMessage());
        }
    }

    private void validateCustomCode(String customCode) {
        if (!customCode.matches("^[a-zA-Z0-9]{3,10}$")) {
            throw new InvalidUrlException("Custom code must be alphanumeric and between 3 and 10 characters");
        }
    }

    private String generateUniqueShortCode() {
        String code;
        do {
            code = generateRandomCode();
        } while (urlRepository.existsByShortCode(code));
        return code;
    }

    private String generateRandomCode() {
        StringBuilder sb = new StringBuilder(CODE_LENGTH);
        for (int i = 0; i < CODE_LENGTH; i++) {
            sb.append(CHARACTERS.charAt(random.nextInt(CHARACTERS.length())));
        }
        return sb.toString();
    }

    private UrlResponse convertToResponse(ShortUrl shortUrl) {
        String fullShortUrl = buildShortUrl(shortUrl.getShortCode());
        return new UrlResponse(
                shortUrl.getId(),
                shortUrl.getOriginalUrl(),
                shortUrl.getShortCode(),
                fullShortUrl,
                shortUrl.getClickCount(),
                shortUrl.getCreatedAt()
        );
    }

    private String buildShortUrl(String shortCode) {
        try {
            return ServletUriComponentsBuilder.fromCurrentContextPath()
                    .path("/{shortCode}")
                    .buildAndExpand(shortCode)
                    .toUriString();
        } catch (Exception e) {
            return "http://localhost:8080/" + shortCode;
        }
    }
}
