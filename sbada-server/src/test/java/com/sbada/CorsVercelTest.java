package com.sbada;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.web.servlet.MockMvc;

/**
 * 2026-11-29 Vercel 배포: Vercel 에 올린 웹 화면(https://*.vercel.app)이 맥 서버를 부를 수 있는지(CORS 사전 요청).
 * REST(/api/**)와 물품 목록 GraphQL(/graphql) 둘 다 허용하고, 다른 사이트는 막는다.
 */
@SpringBootTest(properties = {
        "spring.datasource.url=jdbc:h2:mem:sbada-cors-test;DB_CLOSE_DELAY=-1",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "sbada.seed.enabled=false",
        "sbada.ai.provider=fallback",
        "sbada.ai.google.api-key=",
        "sbada.push.fcm.enabled=false",
        "sbada.jwt.secret-file=./build/test-data/.jwt-secret",
        "sbada.upload.dir=./build/test-data/uploads",
        "sbada.cors.allowed-origins=https://*.vercel.app"
})
@AutoConfigureMockMvc
class CorsVercelTest {

    @Autowired
    MockMvc mvc;

    @Test
    void vercel화면은_API와_GraphQL을_부를_수_있다() throws Exception {
        for (String path : new String[] {"/api/auth/login", "/graphql"}) {
            mvc.perform(options(path)
                            .header("Origin", "https://sbada-app.vercel.app")
                            .header("Access-Control-Request-Method", "POST")
                            .header("Access-Control-Request-Headers", "authorization,content-type"))
                    .andExpect(status().isOk())
                    .andExpect(header().string("Access-Control-Allow-Origin", "https://sbada-app.vercel.app"));
        }
    }

    @Test
    void 다른_사이트는_막는다() throws Exception {
        mvc.perform(options("/graphql")
                        .header("Origin", "https://evil.example.com")
                        .header("Access-Control-Request-Method", "POST"))
                .andExpect(status().isForbidden());
    }
}
