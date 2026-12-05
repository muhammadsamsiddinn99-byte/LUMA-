# v0.5 ritim doğrulama senaryoları

1. Aynı task iki kez tamamlanamaz.
2. Gelecek tarihli task tamamlanamaz.
3. Postpone, completion sayılmaz.
4. Telafi görevi sourceTaskId ile kaynak göreve bağlıdır.
5. Geçmiş finalized period yeniden değiştirilemez.
6. MISSED olaydır; RESTING ritim durumudur.
7. Hedef küçültme geçmiş period kayıtlarını silmez.
8. Haftalık dönem tamamlanınca achievement ilerlemesi tek kez artar.
