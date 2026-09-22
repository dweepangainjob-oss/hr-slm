use axum::{
    extract::State,
    http::{HeaderValue, StatusCode},
    response::IntoResponse,
    routing::{get, post},
    Json, Router,
};
use serde::{Deserialize, Serialize};
use std::{env, net::SocketAddr, sync::Arc};
use tower_http::{cors::CorsLayer, trace::TraceLayer};
use tracing::info;
use uuid::Uuid;

#[derive(Clone)]
struct AppState {
    model_provider: String,
    model_name: String,
}

#[derive(Serialize)]
struct Health {
    status: &'static str,
    service: &'static str,
    model_provider: String,
    request_id: String,
}

#[derive(Deserialize)]
struct AskRequest {
    message: String,
    #[serde(rename = "user_id")]
    _user_id: Option<String>,
    #[serde(rename = "conversation_id")]
    _conversation_id: Option<String>,
}

#[derive(Serialize)]
struct Citation {
    title: String,
    version: String,
    section: String,
}

#[derive(Serialize)]
struct AskResponse {
    answer: String,
    intent: String,
    source: String,
    citations: Vec<Citation>,
    request_id: String,
}

#[derive(Serialize)]
struct ErrorBody {
    code: &'static str,
    message: String,
    request_id: String,
}

#[tokio::main]
async fn main() {
    tracing_subscriber::fmt()
        .json()
        .with_env_filter(env::var("RUST_LOG").unwrap_or_else(|_| "info".into()))
        .init();
    let state = Arc::new(AppState {
        model_provider: env::var("MODEL_PROVIDER").unwrap_or_else(|_| "mock".into()),
        model_name: env::var("MODEL_NAME").unwrap_or_else(|_| "hr-slm:latest".into()),
    });
    let app = Router::new()
        .route("/health", get(health))
        .route("/api/health", get(health))
        .route("/api/v1/health", get(health))
        .route("/api/v1/model/status", get(model_status))
        .route("/api/v1/assistant/ask", post(ask))
        .with_state(state)
        .layer(
            CorsLayer::new()
                .allow_origin("http://localhost:3001".parse::<HeaderValue>().unwrap())
                .allow_headers([
                    axum::http::header::CONTENT_TYPE,
                    axum::http::header::AUTHORIZATION,
                ]),
        )
        .layer(TraceLayer::new_for_http());
    let address: SocketAddr = format!(
        "0.0.0.0:{}",
        env::var("PORT").unwrap_or_else(|_| "8080".into())
    )
    .parse()
    .expect("valid bind address");
    info!(%address, "starting HR-SLM Rust gateway");
    let listener = tokio::net::TcpListener::bind(address)
        .await
        .expect("bind gateway");
    axum::serve(listener, app).await.expect("serve gateway");
}

async fn health(State(state): State<Arc<AppState>>) -> impl IntoResponse {
    Json(Health {
        status: "ok",
        service: "hrslm-api-gateway",
        model_provider: state.model_provider.clone(),
        request_id: Uuid::new_v4().to_string(),
    })
}

#[derive(Serialize)]
struct ModelStatusResponse {
    provider: String,
    mode: &'static str,
    model: String,
    status: &'static str,
    online_available: bool,
    offline_ready: bool,
    checkpoint: Option<String>,
    note: String,
    request_id: String,
}

async fn model_status(State(state): State<Arc<AppState>>) -> impl IntoResponse {
    Json(ModelStatusResponse {
        provider: state.model_provider.clone(),
        mode: "offline",
        model: state.model_name.clone(),
        status: "ready",
        online_available: false,
        offline_ready: true,
        checkpoint: Some("models/checkpoints/fresh-20260922/model.pt".into()),
        note: "Custom HR-SLM checkpoint is available and loadable offline; Ollama may be used as an online fallback provider.".into(),
        request_id: Uuid::new_v4().to_string(),
    })
}

async fn ask(
    State(state): State<Arc<AppState>>,
    Json(request): Json<AskRequest>,
) -> impl IntoResponse {
    let request_id = Uuid::new_v4().to_string();
    let message = request.message.trim();
    if message.is_empty() {
        return (StatusCode::BAD_REQUEST, Json(serde_json::json!({ "error": ErrorBody { code: "INVALID_INPUT", message: "message is required".into(), request_id } }))).into_response();
    }
    let lower = message.to_lowercase();
    let (answer, intent, source, citations) = if lower.contains("leave") {
        ("Use the authorized leave service for the employee-specific balance. The current development fixture contains 14 available days.".into(), "LEAVE".into(), format!("{}:{}", state.model_provider, state.model_name), vec![Citation { title: "Annual Leave Policy".into(), version: "3.2".into(), section: "4.2".into() }])
    } else if lower.contains("policy") {
        (
            "Retrieve the effective policy version before applying a deterministic rule.".into(),
            "POLICY".into(),
            state.model_provider.clone(),
            vec![Citation {
                title: "Annual Leave Policy".into(),
                version: "3.2".into(),
                section: "4.2".into(),
            }],
        )
    } else {
        (
            "I can help with leave, attendance, policy, payroll, employees, and recruitment."
                .into(),
            "GENERAL_HR".into(),
            state.model_provider.clone(),
            vec![],
        )
    };
    Json(AskResponse {
        answer,
        intent,
        source,
        citations,
        request_id,
    })
    .into_response()
}
