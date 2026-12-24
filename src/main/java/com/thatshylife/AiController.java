package com.thatshylife;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Optional AI helpers for the entry screen, exposed under {@code /api/ai}.
 * <p>
 *     Authentication comes for free: {@link AuthFilter} rejects every path outside {@code /api/auth/} that lacks a valid
 *     JWT, so these endpoints need no extra check. The entry text is passed straight to {@link AiService} and is never
 *     logged or stored here.
 * </p>
 */
@RestController
@RequestMapping("/api/ai")
@CrossOrigin(origins = {
        "http://localhost:8080",
        "http://localhost:60148",
        "https://that-shy-life-journaling-app.onrender.com",
        "https://that-shy-life-web.onrender.com",
        "https://that-shy-life-journaling-app-staging.onrender.com",
        "https://that-shy-life-web-staging.onrender.com",
})
public class AiController {
    private static final int MIN_ENTRY_CHARS = 20;

    @Autowired
    private AiService aiService;

    /**
     * Request body for {@link #suggestTitles(TitleRequest)}: {@code {"content":"..."}}.
     */
    public record TitleRequest(String content) {
    }


    /**
     * Returns a few title ideas for the entry text in the request body.
     * <p>
     * Responds {@code 200} with {@code {"titles":[...]}}, {@code 400} if the text is too short, or {@code 503}
     * if the AI is unavailable for any reason (not configured, daily allowance used up, network error). The
     * client should treat 503 as "carry on and type your own title", not as a failure.
     * </p>
     */
    @PostMapping("/titles")
    public ResponseEntity<?> suggestTitles(@RequestBody AiController.TitleRequest body) {
        String content = body.content() == null ? "" : body.content().trim();

        if (content.length() < MIN_ENTRY_CHARS) {
            return ResponseEntity.badRequest()
                    .body(Map.of("error", "Write a little more before asking for title ideas"));
        }

        try {
            List<String> titles = aiService.suggestTitles(content);
            return ResponseEntity.ok(Map.of("titles", titles));
        } catch (AiService.AiUnavailableException e) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(Map.of("error", "AI suggestions are unavailable right now"));
        }

    }
}
