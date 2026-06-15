$folder = "stitch_screens"
if (-not (Test-Path -Path $folder)) {
    New-Item -ItemType Directory -Path $folder | Out-Null
}

$screens = @(
    @{
        name="Premium_Effects_Equalizer"
        img="https://lh3.googleusercontent.com/aida/AP1WRLvr_82v8L5nK3C2qVxlO0byof2GGNm2gzrKn5ojH2spXNfBupqrTQI4sJHIPuDr4gkxdgjmwnVNLmjIe-rJ9MDqqLZB4VCxxEdgSoYFk49pkNDBDj5R9rT74FF26VDy7Wq6ca9iKsOD1usgpRaldz1GT4uj5798WQXoDXm15q7U4FQSC3gq_VAiZY_AfNgedUfOkbGB210V6kRN8MIc5zNbXoM77Jl04EtterLPnrVPqy1qvFNhZxJpr16k"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGM4MjhlYTMwODUzZjkxNDYxMjk1MmE3EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Now_Playing_Lyrics_Player"
        img="https://lh3.googleusercontent.com/aida/AP1WRLtwmjch7hGLWG2AS_Qigm1z8r5gaOA-LS11sbIEHoWt-R8RUzGg2Z8rR3J4gai5YhPwqJcH6O68HbB8Zq_l09K_mmMMGKq-aLvgE2VX-oabBdttnS-qj7YpYeV77Mvdz0gPg7a96rCoIIQRFMNXUCj5CygoMphrGQE2RuvkKt3Ih4BXzt9SMLSDR2hqlOVGwBPoyz4S3AivhPHfYI8O9jjVTI1Qgu1cGO-LdJoCkrZEpFmT4lwmfCotjkQ"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGRlMGJjZTgwODUzZjkxNDYxMjk1MmE3EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Premium_Visualizer_Immersive_Waves"
        img="https://lh3.googleusercontent.com/aida/AP1WRLvMuyKlmfBL4kbHoFouf3dNLIqFpWjko1cblgZQNS-aBTX1VxtxSb25uf9PM-OxJQpYagfKyBDpRzXJ7TDLMgL77ehPrfidpqb1D_p5W3_wTVafnmmE7EG-jVP6MmWTQGArOqCgGN5tnH1NFRpayWVtbQlTSW6d7tWsB3vf_liwEKqQ3KDDuYkr3S0QAqJVC4L1DZ0iju8PtV49Qze33VgtDdmzgwvL46RhpzxlAzFj2DgQA7ZU3nDG_jPw"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGQ3ODM1YmMwOGE2MjJkOWU0MTA4NTY3EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Premium_Profile_Settings"
        img="https://lh3.googleusercontent.com/aida/AP1WRLtRHZrdMFG5jP1LuHWlTxc-hECcN0lMIj3R-rWwBZ08xGKGgH2wqo8vhjPX8gyBXwXzGNXw79ajBhWNNnFxZwLg4AL0PeWritmXQOtLXGIpSJtWSQk7MidVUghhfwYP1zCcKRLH-vMQxOzj4WS_AIdS-tqQAp3itA6EzEl829UKjFjTOs6u6ra2Aqzcf0PNNsoHdXNOU3A-0oxVWCpfUkAfIjVzpZ6gg_KwbytmqPaV_292zKa5W2w7vDNo"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGM2NzMxM2IwOGE2MGEyMDAzMzZiNzE0EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Premium_Friends_Social"
        img="https://lh3.googleusercontent.com/aida/AP1WRLt09fvd8SGCIINXP2IWtrpJnKAWquYRBmXY4gBCK8JDhyWKp1b0SzACW1tYgpKW1Ti5qK2wYopgmf39ZcPkzCwysjEmKbHh4Zg5OOFERbr4qBSs3s0XzXenZmFtpZx_rMtSG6qS0CkTW08QxfmuI4Cou9EfdNoiieWE6zeMFminXQPFbF5tOKcDuYQKS9j_tL18qv0yif5phikfzzjVWSdv3E0Z0npmvYkQGJAlWnDRmP3pDSGqqhHsyHY"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzUzN2EwOGIwYWEyMzRmNTBiMzBiYmU0NTY1ODdhOTI0EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="logo"
        img="https://lh3.googleusercontent.com/aida/AP1WRLsbqRf_9T0GbvpDkaVQysW3DCw6p2C_TuU4G5Oa6VqKSgROoPdTVp2YB6f1PsTthUhWt53KmJ_Ng3OXh3O86780AH15Na1sW97A4JNd_gF5_5GqW-lBedFUvaAveHHYOovfBoOLdH2Sls8W0KIlkQkkAnjh8vQ4eGYAlNXhXr6QxRKze47OXwRpNkxgNH6rzca8qANplgQ35bq_JoDHrGpPFISnXLmny170zB3jOx3SpWZxTxQC-2Uip9Uhu2m-HNkIzSre0GOQbg"
        html=""
    },
    @{
        name="Premium_Home_Refined_Genre_Cards"
        img="https://lh3.googleusercontent.com/aida/AP1WRLvxRhE_t4IbYvHKytvGHb8ktH1H2JDHwKcY4YWArySYDuFNivgccLiI_2dd9ei-nFonIYvUy0W98NzwmvyepRW8lfn-KmceWs51_hccFUAP5IuyZWOcZHZbv5O5fA74_YV9Po30_KglRat_FWSxCRkyK5RjcKC2zrdN2DJNpd2oYu8QZ-MLQ3fnfoQSxiCdTCjGdg2gfLxcsjWz13g5-UWl6rqCzx1zPOL_fo345MgFHyX7HQXM_FlLKIaR"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGUwM2RlODkwODUzZjkxNDYxMjk1MmE3EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Create_New_Collection_Premium_Curation"
        img="https://lh3.googleusercontent.com/aida/AP1WRLunFeTfzWexl2520b-Y8T48T8X4ITNCnr7Yavut0H1b5a4QtJpTl6R73NEal7ock1Fep5j6wFSUXL7wyfwqg8dvCQey5MnFNuzGFS-uBr-C2Hkwr3IXBG40qh6Du4vE3Rxj9ZkjlI4JmJUVWC6Awar-o_2FN8mU8SyqtgrzNfr_MXdgKxkqipUzf2yNYtGs3DNIE5-bhEuL-KZjGMqCNTGfX1_uH1gOM6S1SxIuSQxNT0YJ0HJVqUN5hNlm"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGQ1OWI4ZTIwODUzZjkxNDYxMjk1MmE3EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Listen_Together_Premium_Sync_Social"
        img="https://lh3.googleusercontent.com/aida/AP1WRLspirNJgBFZgZlU8L0vy_WS4qdMEMXtvhklIfu0bQdXKszsZfYgJyt_6aR_9NJ9vNes_WwfWwaSL-HoIJhcLKtmeu7ojoQZ28nVBAbtSp0Jh75rflIUQubFNhHAC2QgR4jv94FChjYwk4bZglsOBn-qQGGkrQqHneKTxAADcDPIeOotNPRU83eyAzex1HaqhU2eT59OChH6O9I1RKS3QIFJoyQzbfs0LGmqe3xIt3_D6trlgwwNL5v_YUE"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGNkZTU5MjEwMjNiZTE3YzY5MzAzNjNiEgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Premium_Liked_Songs_Empty_State"
        img="https://lh3.googleusercontent.com/aida/AP1WRLutKvovuXgCRUDoclBoLzlz33_HwEtBjNa0zYhWbVNo1MRmVYXyLM6YY_TEUYozsrwH0a2YNR18d6kMxTAArQEBH12K6uhTZcOaGYowHvPWPgxWDwb061Lj1vXXxoUwCNypfJdRt03Ukwluf7_2a2lrLhSIMBtq_4kUVUUFWYMRMiGcsMz3x7TTPrAjBTgjq7mVf5Lnui-E2fqYLv_UNDigneVxsY6NQ7_t6rcnoG9eXpRyM2k_OdXJD2KL"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGQwNzA5ZGUwMjNiZTE3YzY5MzAzNjNiEgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Premium_Wavvy_Settings"
        img="https://lh3.googleusercontent.com/aida/AP1WRLu38PiwoCGzKviiaBy5ytl1nFscw0_S8_3FoBKqBsq1WJJUf-1C1cySBrM-eTo7dAIECSOz-3utBXqUnUz0K1xeEquBCbrODZFmofpxZBAHac4vuS-_PZg03cTzHOgo5Ko7tMac0jJjA-esxtamefxvMm4ovsx_nNZJWlBIuvdCXkSHcC9WUTZ4q7_gIAgTpBreUAvgYaMxkFCvnJw-dAnMIEd_GjvoCtgQF2n2Xzk0H58sJfTmNE6QWUo"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzQyZDUzYTI1N2JkNjRiZmE5OTAzZGI0ZGQ3ZjNmMTE2EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Player_Recently_Played_Smart_Playlists"
        img="https://lh3.googleusercontent.com/aida/AP1WRLt3HMkPDQHRf21kqmnZwLruHefLsUaz8HsdGMzKFa4UNio4DPvv4PaEWGE-Pt9GqNJjX7kszkczklDVBw-g0UQCY91ZfqSYIIQWrIDeoOVEFYPdi_6gxDWs5fSzvNryQoiPXrnb4N9AUepVJU1URcdXnmt4m7VStysQJUlN4zUfij_hu-bC0fJVKma2zKOgFcwpg9yQIUdZqr49n-DwvJYNS1xIZtjS3JQEBfpV7LEMLhIl_J4kpDoDKrk"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGM5YjUzZmYwOGE2MjJkOWU0MTA4NTY3EgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Premium_Setup_Elegant_Onboarding"
        img="https://lh3.googleusercontent.com/aida/AP1WRLvPYEAnwHyQE8DbnqMD7X50xgZEZcEgpQIDyCJaNM8LX2PhGjGMWVKZAIy6RlokrO921O4nbMAilpOmzpPcwLDbYlQiPJSBFt672U5A5fkXkAOiWl5PFVgRSfl9a7GPUTG7pyQSbumEWhnQGczYQhjomjrrbw3aZ0gs32XqEGDeLJ4vSwHXruBVpzIPlqN2VYOM5p4IKjxhQWoQPMvjkHrJ2CJjsANiU-KWGbFCOVzMl0jRtAXAggfEITA"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sXzAwMDY1Mzk5OGRhYzRkZmEwODUzZjA2YzU1MDc0ZTgwEgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    },
    @{
        name="Created_Playlist_Premium_View"
        img="https://lh3.googleusercontent.com/aida/AP1WRLtmC8ZoE7Hqa9bG1IE_09eCjN0ZyGd80bRW-dNZy4X2CJpZeQCM7ltfKaAHVMqW2dBftV4cqt-wGEsDI0hR0XkHM92lEAEReNV3S93V3bUDNdjSa3c1gnURRZ_snzL2yFYXV5T-2NItKjMLTHA8e_0I3_KNoFSdedS6-__h-fRrOBWS0XthFVtjsX6KoJ6zxkXibDgdU_shPI9Dm-vx9mCliIwNJm5_k0g4JhgRqk-54gtrStouSrtkUbnk"
        html="https://contribution.usercontent.google.com/download?c=CgthaWRhX2NvZGVmeBJ8Eh1hcHBfY29tcGFuaW9uX2dlbmVyYXRlZF9maWxlcxpbCiVodG1sX2E1NmMyNzU3NWYwODRlOTJiNDU4MDEyMmZiNTIzN2YyEgsSBxDW6NOq4RIYAZIBJAoKcHJvamVjdF9pZBIWQhQxODMyMDYzNTY5NDM0NjI5ODgzNw&filename=&opi=89354086"
    }
)

foreach ($screen in $screens) {
    if ($screen.img) {
        $imgPath = "$folder\$($screen.name).png"
        Write-Host "Downloading $($screen.name).png..."
        curl.exe -L -s $screen.img -o $imgPath
    }
    if ($screen.html) {
        $htmlPath = "$folder\$($screen.name).html"
        Write-Host "Downloading $($screen.name).html..."
        curl.exe -L -s $screen.html -o $htmlPath
    }
}
Write-Host "All downloads completed."
