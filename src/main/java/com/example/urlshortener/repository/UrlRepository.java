package com.example.urlshortener.repository;

import com.example.urlshortener.entity.ShortUrl;
import com.example.urlshortener.entity.User;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface UrlRepository extends JpaRepository<ShortUrl, Long> {
    Optional<ShortUrl> findByShortCode(String shortCode);
    boolean existsByShortCode(String shortCode);
    Page<ShortUrl> findByUser(User user, Pageable pageable);
    Page<ShortUrl> findByUserAndShortCodeContainingIgnoreCase(User user, String shortCode, Pageable pageable);
    List<ShortUrl> findTop5ByUserOrderByClickCountDesc(User user);
}
