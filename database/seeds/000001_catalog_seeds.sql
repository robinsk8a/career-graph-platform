-- =============================================================================
-- CAREER DATABASE MASTER CATALOG SEEDS (v1.0)
-- Schema: career
-- Target Engine: PostgreSQL 18
-- Description: Standard curated catalog of technologies and skills with
--              slugs, categories, descriptions, and icon/documentation references.
-- =============================================================================

SET search_path TO career, public;

-- =============================================================================
-- SECTION 1: MASTER TECHNOLOGIES CATALOG
-- =============================================================================

INSERT INTO technologies (id, name, slug, category, description, icon_url, official_docs_url) VALUES
    -- Programming Languages
    ('a0000001-0000-0000-0000-000000000001', 'Go', 'go', 'language', 'Statically typed, compiled programming language designed at Google for high-concurrency systems.', 'https://cdn.simpleicons.org/go', 'https://go.dev/doc/'),
    ('a0000001-0000-0000-0000-000000000002', 'TypeScript', 'typescript', 'language', 'Typed superset of JavaScript that compiles to clean JavaScript output.', 'https://cdn.simpleicons.org/typescript', 'https://www.typescriptlang.org/docs/'),
    ('a0000001-0000-0000-0000-000000000003', 'Python', 'python', 'language', 'High-level, interpreted programming language known for readability and rich ecosystem.', 'https://cdn.simpleicons.org/python', 'https://docs.python.org/3/'),
    ('a0000001-0000-0000-0000-000000000004', 'SQL', 'sql', 'language', 'Domain-specific language used in programming and designed for managing data in RDBMS.', 'https://cdn.simpleicons.org/postgresql', 'https://www.postgresql.org/docs/current/'),
    ('a0000001-0000-0000-0000-000000000005', 'Rust', 'rust', 'language', 'Systems programming language focusing on safety, memory safety without garbage collection, and speed.', 'https://cdn.simpleicons.org/rust', 'https://www.rust-lang.org/learn'),
    ('a0000001-0000-0000-0000-000000000006', 'Java', 'java', 'language', 'Object-oriented, class-based, high-level programming language.', 'https://cdn.simpleicons.org/openjdk', 'https://dev.java/'),
    ('a0000001-0000-0000-0000-000000000007', 'C++', 'cpp', 'language', 'High-performance general-purpose programming language created as an extension of C.', 'https://cdn.simpleicons.org/cplusplus', 'https://en.cppreference.com/w/'),
    ('a0000001-0000-0000-0000-000000000008', 'HTML5', 'html5', 'language', 'Standard markup language for documents designed to be displayed in a web browser.', 'https://cdn.simpleicons.org/html5', 'https://developer.mozilla.org/en-US/docs/Web/HTML'),
    ('a0000001-0000-0000-0000-000000000009', 'CSS3', 'css3', 'language', 'Style sheet language used for describing the presentation of a document written in HTML.', 'https://cdn.simpleicons.org/css3', 'https://developer.mozilla.org/en-US/docs/Web/CSS'),
    ('a0000001-0000-0000-0000-000000000010', 'Bash', 'bash', 'language', 'Unix shell and command language for system scripting and task automation.', 'https://cdn.simpleicons.org/gnubash', 'https://www.gnu.org/software/bash/manual/'),

    -- Frameworks & Libraries
    ('a0000001-0000-0000-0000-000000000011', 'SvelteKit', 'sveltekit', 'framework', 'Full-stack web framework built on Svelte providing SSR, routing, and serverless capabilities.', 'https://cdn.simpleicons.org/svelte', 'https://kit.svelte.dev/docs'),
    ('a0000001-0000-0000-0000-000000000012', 'Svelte', 'svelte', 'framework', 'Cybernetically enhanced web UI framework compiling components to pure DOM code.', 'https://cdn.simpleicons.org/svelte', 'https://svelte.dev/docs'),
    ('a0000001-0000-0000-0000-000000000013', 'Chi', 'go-chi', 'framework', 'Lightweight, idiomatic and composable router for building Go HTTP services.', 'https://cdn.simpleicons.org/go', 'https://github.com/go-chi/chi'),
    ('a0000001-0000-0000-0000-000000000014', 'Gin', 'gin', 'framework', 'High-performance HTTP web framework written in Go featuring a martini-like API.', 'https://cdn.simpleicons.org/gin', 'https://gin-gonic.com/docs/'),
    ('a0000001-0000-0000-0000-000000000015', 'FastAPI', 'fastapi', 'framework', 'Modern, high-performance web framework for building APIs with Python based on standard type hints.', 'https://cdn.simpleicons.org/fastapi', 'https://fastapi.tiangolo.com/'),
    ('a0000001-0000-0000-0000-000000000016', 'React', 'react', 'framework', 'JavaScript library for building user interfaces with declarative component hierarchy.', 'https://cdn.simpleicons.org/react', 'https://react.dev/'),
    ('a0000001-0000-0000-0000-000000000017', 'Next.js', 'nextjs', 'framework', 'React framework for server-rendered and statically generated full-stack web applications.', 'https://cdn.simpleicons.org/nextdotjs', 'https://nextjs.org/docs'),
    ('a0000001-0000-0000-0000-000000000018', 'Tailwind CSS', 'tailwindcss', 'framework', 'Utility-first CSS framework for rapid modern UI development.', 'https://cdn.simpleicons.org/tailwindcss', 'https://tailwindcss.com/docs'),
    ('a0000001-0000-0000-0000-000000000019', 'Node.js', 'nodejs', 'framework', 'JavaScript runtime built on Chrome V8 engine for server-side asynchronous execution.', 'https://cdn.simpleicons.org/nodedotjs', 'https://nodejs.org/en/docs/'),

    -- Databases & Storage
    ('a0000001-0000-0000-0000-000000000020', 'PostgreSQL', 'postgresql', 'database', 'Advanced open-source relational database supporting thick business logic, JSONB, and CTEs.', 'https://cdn.simpleicons.org/postgresql', 'https://www.postgresql.org/docs/'),
    ('a0000001-0000-0000-0000-000000000021', 'Redis', 'redis', 'database', 'In-memory key-value data structure store used as a database, cache, and message broker.', 'https://cdn.simpleicons.org/redis', 'https://redis.io/docs/'),
    ('a0000001-0000-0000-0000-000000000022', 'MongoDB', 'mongodb', 'database', 'Document-oriented NoSQL database program using JSON-like documents with schema.', 'https://cdn.simpleicons.org/mongodb', 'https://www.mongodb.com/docs/'),
    ('a0000001-0000-0000-0000-000000000023', 'Elasticsearch', 'elasticsearch', 'database', 'Distributed, RESTful search and analytics engine for structured and unstructured data.', 'https://cdn.simpleicons.org/elasticsearch', 'https://www.elastic.co/guide/index.html'),
    ('a0000001-0000-0000-0000-000000000024', 'SQLite', 'sqlite', 'database', 'Small, fast, self-contained, high-reliability, full-featured SQL database engine.', 'https://cdn.simpleicons.org/sqlite', 'https://www.sqlite.org/docs.html'),

    -- DevOps, Cloud & Infrastructure
    ('a0000001-0000-0000-0000-000000000025', 'Docker', 'docker', 'devops_cloud', 'Platform for developing, shipping, and running applications in lightweight containers.', 'https://cdn.simpleicons.org/docker', 'https://docs.docker.com/'),
    ('a0000001-0000-0000-0000-000000000026', 'Kubernetes', 'kubernetes', 'devops_cloud', 'Automated container orchestration system for deploying, scaling, and managing cloud-native apps.', 'https://cdn.simpleicons.org/kubernetes', 'https://kubernetes.io/docs/'),
    ('a0000001-0000-0000-0000-000000000027', 'AWS', 'aws', 'devops_cloud', 'Comprehensive on-demand cloud computing platform provided by Amazon.', 'https://cdn.simpleicons.org/amazonwebservices', 'https://docs.aws.amazon.com/'),
    ('a0000001-0000-0000-0000-000000000028', 'Google Cloud Platform', 'gcp', 'devops_cloud', 'Suite of cloud computing services running on the same infrastructure that Google uses.', 'https://cdn.simpleicons.org/googlecloud', 'https://cloud.google.com/docs'),
    ('a0000001-0000-0000-0000-000000000029', 'Terraform', 'terraform', 'devops_cloud', 'Infrastructure as code software tool providing a consistent CLI workflow to manage cloud services.', 'https://cdn.simpleicons.org/terraform', 'https://developer.hashicorp.com/terraform/docs'),
    ('a0000001-0000-0000-0000-000000000030', 'GitHub Actions', 'github-actions', 'devops_cloud', 'CI/CD platform that allows automating build, test, and deployment pipelines.', 'https://cdn.simpleicons.org/githubactions', 'https://docs.github.com/en/actions'),
    ('a0000001-0000-0000-0000-000000000031', 'Nginx', 'nginx', 'devops_cloud', 'Web server that can also be used as a reverse proxy, load balancer, mail proxy and HTTP cache.', 'https://cdn.simpleicons.org/nginx', 'https://nginx.org/en/docs/'),
    ('a0000001-0000-0000-0000-000000000032', 'Linux', 'linux', 'devops_cloud', 'Family of open-source Unix-like operating systems based on the Linux kernel.', 'https://cdn.simpleicons.org/linux', 'https://kernel.org/doc/html/latest/'),

    -- Developer Tools & Ecosystem
    ('a0000001-0000-0000-0000-000000000033', 'Git', 'git', 'tool', 'Distributed version control system for tracking changes in source code during software development.', 'https://cdn.simpleicons.org/git', 'https://git-scm.com/doc'),
    ('a0000001-0000-0000-0000-000000000034', 'Postman', 'postman', 'tool', 'API platform for building, designing, testing, and iterating on HTTP REST & GraphQL APIs.', 'https://cdn.simpleicons.org/postman', 'https://learning.postman.com/docs/'),
    ('a0000001-0000-0000-0000-000000000035', 'Figma', 'figma', 'tool', 'Collaborative web-based vector graphics editor and prototyping tool.', 'https://cdn.simpleicons.org/figma', 'https://help.figma.com/hc/en-us'),
    ('a0000001-0000-0000-0000-000000000036', 'Vite', 'vite', 'tool', 'Next generation frontend tooling with lightning fast HMR and optimized Rollup builds.', 'https://cdn.simpleicons.org/vite', 'https://vitejs.dev/guide/'),
    ('a0000001-0000-0000-0000-000000000037', 'sqlc', 'sqlc', 'tool', 'Compiles SQL queries into type-safe Go, Kotlin, or Python code without ORM overhead.', 'https://cdn.simpleicons.org/sqlite', 'https://docs.sqlc.dev/en/stable/'),
    ('a0000001-0000-0000-0000-000000000038', 'pnpm', 'pnpm', 'tool', 'Fast, disk space efficient package manager for Node.js projects.', 'https://cdn.simpleicons.org/pnpm', 'https://pnpm.io/motivation')
ON CONFLICT (slug) DO UPDATE SET
    name = EXCLUDED.name,
    category = EXCLUDED.category,
    description = EXCLUDED.description,
    icon_url = EXCLUDED.icon_url,
    official_docs_url = EXCLUDED.official_docs_url,
    updated_at = CURRENT_TIMESTAMP;


-- =============================================================================
-- SECTION 2: MASTER SKILLS CATALOG
-- =============================================================================

INSERT INTO skills (id, name, slug, category, description) VALUES
    -- Soft Skills
    ('b0000001-0000-0000-0000-000000000001', 'Technical Leadership', 'technical-leadership', 'soft_skill', 'Guiding engineering teams, establishing architectural standards, and unblocking complex technical roadblocks.'),
    ('b0000001-0000-0000-0000-000000000002', 'Effective Communication', 'effective-communication', 'soft_skill', 'Translating complex architectural tradeoffs to cross-functional stakeholders and writing clear technical specs.'),
    ('b0000001-0000-0000-0000-000000000003', 'Problem Solving', 'problem-solving', 'soft_skill', 'Systematic root cause analysis, algorithmic optimization, and strategic debugging under production constraints.'),
    ('b0000001-0000-0000-0000-000000000004', 'Mentorship & Coaching', 'mentorship', 'soft_skill', 'Elevating junior and mid-level engineers through pair programming, structured code reviews, and career coaching.'),
    ('b0000001-0000-0000-0000-000000000005', 'Adaptability', 'adaptability', 'soft_skill', 'Rapidly learning novel languages, paradigms, and tooling in evolving product ecosystems.'),

    -- Methodologies & Architecture
    ('b0000001-0000-0000-0000-000000000006', 'Scrum', 'scrum', 'methodology', 'Agile framework with iterative sprints, daily standups, backlog refinement, and retrospectives.'),
    ('b0000001-0000-0000-0000-000000000007', 'Kanban', 'kanban', 'methodology', 'Lean workflow management method for defining, managing, and improving service delivery.'),
    ('b0000001-0000-0000-0000-000000000008', 'Test-Driven Development (TDD)', 'tdd', 'methodology', 'Software development process where test cases are authored prior to production implementation.'),
    ('b0000001-0000-0000-0000-000000000009', 'Domain-Driven Design (DDD)', 'ddd', 'methodology', 'Software design approach focusing on modeling software to match a business domain according to input from domain experts.'),
    ('b0000001-0000-0000-0000-000000000010', 'Clean Architecture', 'clean-architecture', 'methodology', 'Layered architecture separating domain logic from external frameworks, databases, and UI mechanisms.'),
    ('b0000001-0000-0000-0000-000000000011', 'CI/CD Pipelines', 'cicd', 'methodology', 'Automated delivery pipelines ensuring continuous integration testing, linting, and zero-downtime deployment.'),
    ('b0000001-0000-0000-0000-000000000012', 'Microservices Architecture', 'microservices', 'methodology', 'Architectural style that structures an application as a collection of loosely coupled, independently deployable services.'),
    ('b0000001-0000-0000-0000-000000000013', 'RESTful API Design', 'restful-api-design', 'methodology', 'Designing idempotent, resource-oriented HTTP APIs following RFC standards and Richardson Maturity Model.'),

    -- Design & UX
    ('b0000001-0000-0000-0000-000000000014', 'UI/UX Design', 'ui-ux-design', 'design', 'Creating intuitive, accessible, and aesthetically pleasing digital interfaces and user flows.'),
    ('b0000001-0000-0000-0000-000000000015', 'Wireframing & Prototyping', 'wireframing', 'design', 'Drafting low-fidelity sketches and interactive prototypes to validate user experience early.'),
    ('b0000001-0000-0000-0000-000000000016', 'Design Systems', 'design-systems', 'design', 'Building scalable tokenized component libraries with strict accessibility (WCAG AA) standards.'),
    ('b0000001-0000-0000-0000-000000000017', 'Responsive Web Design', 'responsive-web-design', 'design', 'Crafting fluid layouts and media queries that adapt seamlessly across mobile, tablet, and ultra-wide displays.'),

    -- Productivity & Collaboration Tools
    ('b0000001-0000-0000-0000-000000000018', 'Jira', 'jira', 'tool', 'Issue tracking and agile project management product developed by Atlassian.'),
    ('b0000001-0000-0000-0000-000000000019', 'Notion', 'notion', 'tool', 'All-in-one productivity and database workspace for team engineering wikis and roadmaps.'),
    ('b0000001-0000-0000-0000-000000000020', 'Confluence', 'confluence', 'tool', 'Corporate documentation and knowledge base management tool.')
ON CONFLICT (slug) DO UPDATE SET
    name = EXCLUDED.name,
    category = EXCLUDED.category,
    description = EXCLUDED.description,
    updated_at = CURRENT_TIMESTAMP;
