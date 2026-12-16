app [Context, program] {
	http: "https://github.com/roc-lang/http/releases/download/2.0.0/6ZUwqYhCS8PU9Mo6MF7oV82ET2o7KYb57CLKDq4cq4sS.tar.zst",
	web: platform "https://github.com/roc-lang/basic-webserver/releases/download/0.22.0/BM2BUXA8mwbcoKPUfRV8cLtsUdnsSBPwjNLPRUJQAQ7Q.tar.zst",
}

import http.Response
import web.Env
import web.OsStr
import web.Server

Context : {}

program = { init!, respond!, shutdown! }

host : Str
host = "127.0.0.1"

port : U16
port = 8080

init! : () => Try({ config : Server.Config, context : Context }, _)
init! = || {
	app_name = Env.var_str!(OsStr.from_str("APP"))?
	root = Env.cwd!()?
	files = Server.file_root_with_cache({ id: "root", path: root, cache: NoStore })

	serve = |at, relative| {
		file = Server.relative_file(relative)?
		Ok(Server.static_file({ at, files, relative: file }))
	}
	routes = [
		serve("/index.html", "index.html")?,
		serve("/rocomotive.js", "rocomotive.js")?,
		serve("/${app_name}.wasm", "${app_name}.wasm")?,
	]

	config =
		Server.default_config
			.with_listen({ host, port })
			.with_file_roots([files])
			.with_native_routes({ ..Server.no_native_routes, files: routes })
	Ok({ config, context: {} })
}

shutdown! : Server.ShutdownReason, Context => Try({}, _)
shutdown! = |_reason, {}| Ok({})

respond! : Server.Request, Context => Try(Server.Outcome, [ServerErr(Str)])
respond! = |_request, {}| {
	Ok(Server.respond(Response.from_status(302).add_header("Location", "/index.html")))
}
