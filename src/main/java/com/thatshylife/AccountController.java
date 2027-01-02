package com.thatshylife;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import jakarta.servlet.http.HttpServletRequest;


/**
 * Account management under /api/account. Kept outside /api/auth so that AuthFilter requires a valid token here.
 */
@RestController
@RequestMapping("/api/account")
@CrossOrigin(origins ={
        "http://localhost:8080",
        "http://localhost:60148",
        "https://that-shy-life-journaling-app.onrender.com",
        "https://that-shy-life-web.onrender.com",
        "https://that-shy-life-journaling-app-staging.onrender.com",
        "https://that-shy-life-web-staging.onrender.com"
})

public class AccountController {

    @Autowired
    private DatabaseManager databaseManager;

    /**
     * Deletes the caller's own account.The user ID comes only from the token, never from the request.
     *
     * @return 204 on success; 500 if nothing was deleted
     */
    @DeleteMapping
    public ResponseEntity<Void> deleteAccount(HttpServletRequest request){
        String userId = (String)request.getAttribute("userId");

        if(!databaseManager.deleteAccount(userId)){
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR).build();
        }
        return ResponseEntity.noContent().build();
    }
}
