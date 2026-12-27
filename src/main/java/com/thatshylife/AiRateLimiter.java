package com.thatshylife;

import org.springframework.stereotype.Component;

import java.time.Clock;
import java.time.LocalDate;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Caps how many AI requests each user can make per day, so one person can't use up the shared free Cloudfre allowance.
 * <p>
 *     Counts live in memory only. They reset whenever the server restarts.
 * </p>
 * <p>
 *     The day rolls over at midnight UTC, which is also when Cloudflare's own daily allowance resets.
 * </p>
 */
@Component
public class AiRateLimiter {
    private static final int MAX_REQUEST_PER_DAY = 20;
    private final Clock clock;
    private final Map<String, DailyCount> counts = new ConcurrentHashMap<>();

    /** Used by Spring: the real clock in UTC */
    public AiRateLimiter(){
        this(Clock.systemUTC());
    }

    /** Package private so tests can pass a fix clock instead of waiting for midnight. */
    AiRateLimiter(Clock clock){
        this.clock = clock;
    }

    private static class DailyCount{
        LocalDate day;
        int count;
    }

    /** Records one request for the user and returns true, or returns false (recording nothing) if they have already
     * reached today's limit.
     * <P>
     *     Every attempt that gats through counts, including ones wgere the AI then fails, so a broken AI can't be
     *     hammered either.
     * </P>
     */
    public boolean tryAcquire(String userId){
        LocalDate today = LocalDate.now(clock);
        DailyCount entry = counts.computeIfAbsent(userId, id-> new DailyCount());

        // Guarding one user entry that can be hit by two requests at once.
        synchronized (entry){
            if(!today.equals(entry.day)){
                entry.day = today;
                entry.count = 0;
            }
            if(entry.count >= MAX_REQUEST_PER_DAY){
                return false;
            }
            entry.count++;
            return true;
        }
    }
}
