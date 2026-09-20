package main

import (
	"fmt"
	"log"
	"net"
	"net/http"
	"os"
	"time"
)

// Gerçek uygulamaların çoğu böyle davranır: açılışta bağımlılığa bağlanır,
// bağlanamazsa RETRY YAPMADAN ölür. "Fail fast" doğru bir tercih —
// ama o zaman sıralamayı orkestratörün garanti etmesi gerekir.
func main() {
	addr := os.Getenv("DB_ADDR")
	if addr == "" {
		addr = "db:5432"
	}

	log.Printf("api: %s adresine baglaniliyor...", addr)
	conn, err := net.DialTimeout("tcp", addr, 2*time.Second)
	if err != nil {
		log.Printf("api: BAGLANTI KURULAMADI: %v", err)
		log.Print("api: cikiliyor (exit 1)")
		os.Exit(1)
	}
	conn.Close()
	log.Print("api: DB hazir, servis aciliyor")

	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintln(w, "api ayakta, DB baglantisi tamam")
	})
	http.HandleFunc("/healthz", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintln(w, "ok")
	})
	log.Fatal(http.ListenAndServe(":8080", nil))
}
